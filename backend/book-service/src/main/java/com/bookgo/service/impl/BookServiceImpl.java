package com.bookgo.service.impl;

import java.util.EnumSet;
import java.util.Locale;
import java.util.Set;
import java.util.UUID;

import com.bookgo.client.UserClient;
import com.bookgo.dto.BookDto;
import com.bookgo.dto.BookRequest;
import com.bookgo.dto.InternalUserDto;
import com.bookgo.dto.PageDto;
import com.bookgo.entity.Book;
import com.bookgo.entity.BookCategory;
import com.bookgo.entity.BookStatus;
import com.bookgo.exception.BusinessException;
import com.bookgo.exception.InvalidCoverException;
import com.bookgo.mapper.BookMapper;
import com.bookgo.repository.BookRepository;
import com.bookgo.repository.BorrowingRepository;
import com.bookgo.service.IBookService;
import com.bookgo.service.ICoverStorage;

import org.springframework.core.io.Resource;
import org.springframework.data.domain.PageRequest;
import org.springframework.http.HttpStatus;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.support.TransactionOperations;

/** The transactions that follow a call to user-service are opened by hand, so that none waits for the network. */
@Service
public class BookServiceImpl implements IBookService {

	private final BookRepository books;

	private final BorrowingRepository borrowings;

	private final BookMapper mapper;

	private final UserClient users;

	private final ICoverStorage covers;

	private final TransactionOperations transaction;

	public BookServiceImpl(BookRepository books, BorrowingRepository borrowings, BookMapper mapper, UserClient users,
			ICoverStorage covers, TransactionOperations transaction) {
		this.books = books;
		this.borrowings = borrowings;
		this.mapper = mapper;
		this.users = users;
		this.covers = covers;
		this.transaction = transaction;
	}

	@Override
	@Transactional(readOnly = true)
	public PageDto<BookDto> searchCatalogue(String text, BookCategory category, int page, int size) {
		return this.mapper.toDto(this.books.search(BookStatus.AVAILABLE, categories(category), pattern(text),
				PageRequest.of(page, size)));
	}

	@Override
	@Transactional(readOnly = true)
	public PageDto<BookDto> searchOwnBooks(UUID userId, String text, BookCategory category, int page, int size) {
		return this.mapper.toDto(
				this.books.searchOwned(userId, categories(category), pattern(text), PageRequest.of(page, size)));
	}

	@Override
	@Transactional(readOnly = true)
	public BookDto getBook(UUID userId, UUID bookId) {
		return this.mapper.toDto(findVisible(userId, bookId));
	}

	@Override
	public BookDto publish(UUID userId, BookRequest request) {
		InternalUserDto owner = this.users.getActiveUser(userId);
		return this.transaction.execute((status) -> {
			this.books.renameOwner(userId, owner.displayName());
			Book book = new Book(userId, owner.displayName());
			describe(book, request);
			return this.mapper.toDto(this.books.saveAndFlush(book));
		});
	}

	@Override
	public BookDto update(UUID userId, UUID bookId, BookRequest request) {
		InternalUserDto owner = this.users.getActiveUser(userId);
		return this.transaction.execute((status) -> {
			this.books.renameOwner(userId, owner.displayName());
			Book book = findOwnForUpdate(userId, bookId);
			refuseWithdrawn(book);
			describe(book, request);
			return this.mapper.toDto(book);
		});
	}

	@Override
	public void withdraw(UUID userId, UUID bookId) {
		this.users.getActiveUser(userId);
		this.transaction.executeWithoutResult((status) -> {
			Book book = findOwnForUpdate(userId, bookId);
			if (book.getStatus() == BookStatus.RESERVED || book.getStatus() == BookStatus.BORROWED) {
				throw unavailable("Ce livre est réservé ou emprunté. Vous pourrez le retirer après son retour.");
			}
			book.withdraw();
			this.borrowings.rejectPendingRequests(bookId);
		});
	}

	@Override
	public BookDto changeCover(UUID userId, UUID bookId, byte[] file) {
		if (file == null) {
			throw new InvalidCoverException();
		}
		this.users.getActiveUser(userId);
		// Checked before the image is opened, then again under the lock.
		this.transaction.executeWithoutResult((status) -> refuseWithdrawn(findOwnForUpdate(userId, bookId)));
		String newCover = this.covers.store(file);
		try {
			CoverChange change = this.transaction.execute((status) -> {
				Book book = findOwnForUpdate(userId, bookId);
				refuseWithdrawn(book);
				String oldCover = book.getCoverPath();
				book.changeCover(newCover);
				return new CoverChange(oldCover, this.mapper.toDto(book));
			});
			if (change.oldCover() != null) {
				this.covers.delete(change.oldCover());
			}
			return change.book();
		}
		catch (RuntimeException ex) {
			this.covers.delete(newCover);
			throw ex;
		}
	}

	@Override
	@Transactional(readOnly = true)
	public Resource getCover(UUID userId, UUID bookId) {
		Book book = this.books.findById(bookId).orElseThrow(BookServiceImpl::notFound);
		// A withdrawn book stays in the list of borrowings of the members who asked for it.
		if (book.isWithdrawn() && !book.isOwnedBy(userId) && !this.borrowings.hasRequested(bookId, userId)) {
			throw notFound();
		}
		String cover = book.getCoverPath();
		if (cover == null) {
			throw notFound();
		}
		Resource file = this.covers.load(cover);
		if (!file.exists()) { // Just replaced by another photo.
			throw notFound();
		}
		return file;
	}

	private Book findVisible(UUID userId, UUID bookId) {
		return checkVisible(userId, this.books.findById(bookId).orElseThrow(BookServiceImpl::notFound));
	}

	private Book findOwnForUpdate(UUID userId, UUID bookId) {
		Book book = checkVisible(userId, this.books.findForUpdate(bookId).orElseThrow(BookServiceImpl::notFound));
		if (!book.isOwnedBy(userId)) {
			throw new AccessDeniedException("Not the owner of the book");
		}
		return book;
	}

	/** A withdrawn book no longer exists for the other members. */
	private static Book checkVisible(UUID userId, Book book) {
		if (book.isWithdrawn() && !book.isOwnedBy(userId)) {
			throw notFound();
		}
		return book;
	}

	private static void refuseWithdrawn(Book book) {
		if (book.isWithdrawn()) {
			throw unavailable("Ce livre est retiré du catalogue. Il ne peut plus être modifié.");
		}
	}

	private static void describe(Book book, BookRequest request) {
		book.describe(request.title(), request.author(), request.category(), request.description(),
				request.condition());
	}

	private static Set<BookCategory> categories(BookCategory category) {
		return (category == null) ? EnumSet.allOf(BookCategory.class) : EnumSet.of(category);
	}

	private static String pattern(String text) {
		if (text == null) {
			return "%";
		}
		return "%" + text.strip().toLowerCase(Locale.ROOT).replaceAll("([\\\\%_])", "\\\\$1") + "%";
	}

	private static BusinessException unavailable(String message) {
		return new BusinessException(HttpStatus.CONFLICT, "BOOK_UNAVAILABLE", message);
	}

	private static BusinessException notFound() {
		return new BusinessException(HttpStatus.NOT_FOUND, "NOT_FOUND", "Ce livre n'est plus disponible.");
	}

	private record CoverChange(String oldCover, BookDto book) {
	}

}
