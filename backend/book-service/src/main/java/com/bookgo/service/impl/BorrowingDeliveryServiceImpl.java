package com.bookgo.service.impl;

import java.util.UUID;

import com.bookgo.dto.ReserveDeliveryRequest;
import com.bookgo.dto.ReservedDeliveryDto;
import com.bookgo.dto.SyncRequest;
import com.bookgo.entity.Borrowing;
import com.bookgo.entity.BorrowingStatus;
import com.bookgo.entity.DeliveryType;
import com.bookgo.exception.BusinessException;
import com.bookgo.mapper.BorrowingMapper;
import com.bookgo.repository.BookRepository;
import com.bookgo.repository.BorrowingRepository;
import com.bookgo.service.IBorrowingDeliveryService;

import org.springframework.http.HttpStatus;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/**
 * Locks the book first, like every change of a borrowing. A repeated event finds the state that it already left, and
 * changes nothing.
 */
@Service
public class BorrowingDeliveryServiceImpl implements IBorrowingDeliveryService {

	private final BorrowingRepository borrowings;

	private final BookRepository books;

	private final BorrowingMapper mapper;

	public BorrowingDeliveryServiceImpl(BorrowingRepository borrowings, BookRepository books, BorrowingMapper mapper) {
		this.borrowings = borrowings;
		this.books = books;
		this.mapper = mapper;
	}

	@Override
	@Transactional
	public ReservedDeliveryDto reserve(UUID borrowingId, ReserveDeliveryRequest request) {
		Borrowing borrowing = findLocked(borrowingId);
		if (borrowing.isOwnedBy(request.borrowerId())) {
			throw new AccessDeniedException("Only the borrower organises the deliveries");
		}
		if (!borrowing.isBorrowedBy(request.borrowerId())) {
			throw notFound();
		}
		UUID linked = borrowing.getDeliveryId(request.type());
		if (linked == null) {
			BorrowingStatus expected = (request.type() == DeliveryType.OUTBOUND) ? BorrowingStatus.ACCEPTED
					: BorrowingStatus.BORROWED;
			if (borrowing.getStatus() != expected) {
				throw conflict("INVALID_BORROWING_STATE",
						"Cet emprunt a changé entre-temps. Cette livraison n'est plus possible.");
			}
			borrowing.linkDelivery(request.type(), request.deliveryId());
		}
		else if (!linked.equals(request.deliveryId())) {
			throw conflict("DELIVERY_ALREADY_EXISTS", "Une livraison est déjà organisée pour cet emprunt.");
		}
		return this.mapper.toReservedDeliveryDto(borrowing);
	}

	@Override
	@Transactional
	public void apply(UUID borrowingId, SyncRequest request) {
		Borrowing borrowing = findLocked(borrowingId);
		UUID delivery = request.deliveryId();
		switch (request.eventType()) {
			case DELIVERY_CREATED -> {
				requireLink(borrowing, request.type(), delivery);
				if (request.type() == DeliveryType.RETURN && borrowing.getStatus() == BorrowingStatus.BORROWED) {
					borrowing.startReturn();
				}
			}
			case OUTBOUND_RECEIVED -> {
				requireLink(borrowing, DeliveryType.OUTBOUND, delivery);
				switch (borrowing.getStatus()) {
					case ACCEPTED -> borrowing.receive(request.occurredAt());
					case BORROWED, RETURNING, COMPLETED -> { // Already applied.
					}
					default -> throw impossible();
				}
			}
			case RETURN_RECEIVED -> {
				requireLink(borrowing, DeliveryType.RETURN, delivery);
				switch (borrowing.getStatus()) {
					case RETURNING -> borrowing.complete(request.occurredAt());
					case COMPLETED -> { // Already applied.
					}
					default -> throw impossible();
				}
			}
			case DELIVERY_CANCELLED -> {
				// Another link, or none: this delivery was already released.
				if (delivery.equals(borrowing.getDeliveryId(request.type()))) {
					cancelDelivery(borrowing, request.type());
				}
			}
		}
	}

	private static void cancelDelivery(Borrowing borrowing, DeliveryType type) {
		switch (borrowing.getStatus()) {
			case ACCEPTED -> borrowing.unlinkDelivery(type);
			case BORROWED, RETURNING -> {
				if (type == DeliveryType.OUTBOUND) { // It was received, so it cannot be cancelled.
					throw impossible();
				}
				borrowing.cancelReturn();
			}
			default -> throw impossible();
		}
	}

	private Borrowing findLocked(UUID borrowingId) {
		// The borrowing is read only after the lock, to see what the previous change left.
		this.borrowings.findBookId(borrowingId).ifPresent(this.books::findForUpdate);
		return this.borrowings.findById(borrowingId).orElseThrow(BorrowingDeliveryServiceImpl::notFound);
	}

	private static void requireLink(Borrowing borrowing, DeliveryType type, UUID deliveryId) {
		if (!deliveryId.equals(borrowing.getDeliveryId(type))) {
			throw conflict("INVALID_BORROWING_STATE", "Cette livraison n'est pas celle de l'emprunt.");
		}
	}

	private static BusinessException impossible() {
		return conflict("INVALID_BORROWING_STATE", "Cet emprunt ne peut pas recevoir cette opération.");
	}

	private static BusinessException conflict(String code, String message) {
		return new BusinessException(HttpStatus.CONFLICT, code, message);
	}

	private static BusinessException notFound() {
		return new BusinessException(HttpStatus.NOT_FOUND, "NOT_FOUND", "Cet emprunt est introuvable.");
	}

}
