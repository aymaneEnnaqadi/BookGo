package com.bookgo.service.impl;

import java.util.EnumSet;
import java.util.Set;
import java.util.UUID;
import java.util.function.Consumer;

import com.bookgo.client.UserClient;
import com.bookgo.dto.BorrowingDto;
import com.bookgo.dto.InternalUserDto;
import com.bookgo.dto.PageDto;
import com.bookgo.entity.Book;
import com.bookgo.entity.BookStatus;
import com.bookgo.entity.Borrowing;
import com.bookgo.entity.BorrowingScope;
import com.bookgo.entity.BorrowingStatus;
import com.bookgo.exception.BusinessException;
import com.bookgo.mapper.BorrowingMapper;
import com.bookgo.repository.BookRepository;
import com.bookgo.repository.BorrowingRepository;
import com.bookgo.service.IBorrowingService;

import org.springframework.data.domain.PageRequest;
import org.springframework.http.HttpStatus;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.support.TransactionOperations;

/**
 * Every change locks the book first, so the changes of one book follow each other. The transactions that follow a
 * call to user-service are opened by hand, so that none waits for the network.
 */
@Service
public class BorrowingServiceImpl implements IBorrowingService {

	private final BorrowingRepository borrowings;

	private final BookRepository books;

	private final BorrowingMapper mapper;

	private final UserClient users;

	private final TransactionOperations transaction;

	public BorrowingServiceImpl(BorrowingRepository borrowings, BookRepository books, BorrowingMapper mapper,
			UserClient users, TransactionOperations transaction) {
		this.borrowings = borrowings;
		this.books = books;
		this.mapper = mapper;
		this.users = users;
		this.transaction = transaction;
	}

	@Override
	@Transactional(readOnly = true)
	public PageDto<BorrowingDto> search(UUID userId, BorrowingScope scope, Set<BorrowingStatus> statuses, UUID bookId,
			int page, int size) {
		Set<BorrowingStatus> wanted = (statuses == null) ? EnumSet.allOf(BorrowingStatus.class) : statuses;
		UUID owner = (scope == BorrowingScope.OUTGOING) ? null : userId;
		UUID borrower = (scope == BorrowingScope.INCOMING) ? null : userId;
		return PageDto.of(this.borrowings.search(owner, borrower, wanted, bookId, PageRequest.of(page, size))
			.map(this.mapper::toDto));
	}

	@Override
	@Transactional(readOnly = true)
	public PageDto<BorrowingDto> searchAll(UUID adminId, Set<BorrowingStatus> statuses, int page, int size) {
		this.users.getActiveUser(adminId);
		Set<BorrowingStatus> wanted = (statuses == null) ? EnumSet.allOf(BorrowingStatus.class) : statuses;
		return PageDto.of(this.borrowings.searchAll(wanted, PageRequest.of(page, size)).map(this.mapper::toDto));
	}

	@Override
	@Transactional(readOnly = true)
	public BorrowingDto getBorrowing(UUID userId, UUID borrowingId) {
		return this.mapper.toDto(find(userId, borrowingId));
	}

	@Override
	public BorrowingDto request(UUID userId, UUID bookId) {
		InternalUserDto borrower = this.users.getActiveUser(userId);
		return this.transaction.execute((status) -> {
			Book book = this.books.findForUpdate(bookId)
				.filter((found) -> !found.isWithdrawn())
				.orElseThrow(() -> notFound("Ce livre n'est plus disponible."));
			if (book.isOwnedBy(userId)) {
				throw new BusinessException(HttpStatus.BAD_REQUEST, "OWN_BOOK_BORROWING",
						"Ce livre est à vous. Vous ne pouvez pas l'emprunter.");
			}
			Borrowing borrowing = this.borrowings.findPendingRequest(bookId, userId).orElseGet(() -> {
				if (book.getStatus() != BookStatus.AVAILABLE) {
					throw conflict("BOOK_UNAVAILABLE", "Ce livre est réservé ou emprunté en ce moment.");
				}
				return this.borrowings.saveAndFlush(new Borrowing(book, userId, borrower.displayName()));
			});
			return this.mapper.toDto(borrowing);
		});
	}

	@Override
	public BorrowingDto accept(UUID userId, UUID borrowingId, String ownerPickupAddress) {
		return change(userId, borrowingId, (borrowing) -> {
			requireOwnerOfPending(userId, borrowing);
			Book book = borrowing.getBook();
			if (book.getStatus() != BookStatus.AVAILABLE) {
				throw conflict("BOOK_UNAVAILABLE", "Ce livre est déjà réservé ou emprunté. "
						+ "Vous pourrez accepter cette demande quand il sera de nouveau disponible.");
			}
			book.reserve();
			borrowing.accept(ownerPickupAddress);
		});
	}

	@Override
	public BorrowingDto reject(UUID userId, UUID borrowingId) {
		return change(userId, borrowingId, (borrowing) -> {
			requireOwnerOfPending(userId, borrowing);
			borrowing.reject();
		});
	}

	@Override
	public BorrowingDto cancel(UUID userId, UUID borrowingId) {
		return change(userId, borrowingId, (borrowing) -> {
			switch (borrowing.getStatus()) {
				case PENDING -> {
					if (!borrowing.isBorrowedBy(userId)) { // The owner refuses the request instead.
						throw new AccessDeniedException("Not the borrower");
					}
				}
				case ACCEPTED -> {
					if (borrowing.getOutboundDeliveryId() != null) {
						throw conflict("INVALID_BORROWING_STATE",
								"Une livraison est déjà organisée. Cet emprunt ne peut plus être annulé ici.");
					}
					borrowing.getBook().release();
				}
				default -> throw changedMeanwhile();
			}
			borrowing.cancel();
		});
	}

	private BorrowingDto change(UUID userId, UUID borrowingId, Consumer<Borrowing> action) {
		this.users.getActiveUser(userId);
		return this.transaction.execute((status) -> {
			// The borrowing is read only after the lock, to see what the previous change left.
			this.borrowings.findBookId(borrowingId).ifPresent(this.books::findForUpdate);
			Borrowing borrowing = find(userId, borrowingId);
			action.accept(borrowing);
			return this.mapper.toDto(borrowing);
		});
	}

	/** A borrowing does not exist for the members that it does not concern. */
	private Borrowing find(UUID userId, UUID borrowingId) {
		return this.borrowings.findById(borrowingId)
			.filter((borrowing) -> borrowing.isOwnedBy(userId) || borrowing.isBorrowedBy(userId))
			.orElseThrow(() -> notFound("Cet emprunt est introuvable."));
	}

	private static void requireOwnerOfPending(UUID userId, Borrowing borrowing) {
		if (!borrowing.isOwnedBy(userId)) {
			throw new AccessDeniedException("Not the owner of the book");
		}
		if (borrowing.getStatus() != BorrowingStatus.PENDING) {
			throw changedMeanwhile();
		}
	}

	private static BusinessException changedMeanwhile() {
		return conflict("INVALID_BORROWING_STATE", "Cet emprunt a changé entre-temps. Cette action n'est plus possible.");
	}

	private static BusinessException conflict(String code, String message) {
		return new BusinessException(HttpStatus.CONFLICT, code, message);
	}

	private static BusinessException notFound(String message) {
		return new BusinessException(HttpStatus.NOT_FOUND, "NOT_FOUND", message);
	}

}
