package com.bookgo.service;

import java.util.Set;
import java.util.UUID;

import com.bookgo.dto.BorrowingDto;
import com.bookgo.dto.PageDto;
import com.bookgo.entity.BorrowingScope;
import com.bookgo.entity.BorrowingStatus;

/** In every method, userId is the authenticated member and adminId an administrator. */
public interface IBorrowingService {

	/** Every status when statuses is null, every book when bookId is null. */
	PageDto<BorrowingDto> search(UUID userId, BorrowingScope scope, Set<BorrowingStatus> statuses, UUID bookId,
			int page, int size);

	/** Every borrowing, the newest first, for an administrator. Every status when statuses is null. */
	PageDto<BorrowingDto> searchAll(UUID adminId, Set<BorrowingStatus> statuses, int page, int size);

	BorrowingDto getBorrowing(UUID userId, UUID borrowingId);

	/** Asks for a book. A request that still waits for an answer is returned instead of a second one. */
	BorrowingDto request(UUID userId, UUID bookId);

	/** Accepts the request and reserves the book. */
	BorrowingDto accept(UUID userId, UUID borrowingId, String ownerPickupAddress);

	BorrowingDto reject(UUID userId, UUID borrowingId);

	/** Before any delivery. An accepted borrowing makes the book available again. */
	BorrowingDto cancel(UUID userId, UUID borrowingId);

}
