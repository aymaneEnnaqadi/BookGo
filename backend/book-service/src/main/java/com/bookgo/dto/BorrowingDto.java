package com.bookgo.dto;

import java.time.Instant;
import java.util.UUID;

import com.bookgo.entity.BookStatus;
import com.bookgo.entity.BorrowingStatus;

/** A borrowing as its owner and its borrower see it. It never contains the address of the owner. */
public record BorrowingDto(UUID id, UUID bookId, String bookTitle, String bookAuthor, String bookCoverUrl,
		BookStatus bookStatus, UUID ownerId, String ownerName, UUID borrowerId, String borrowerName,
		BorrowingStatus status, Instant createdAt, Instant acceptedAt, Instant borrowedAt, Instant returnedAt,
		UUID outboundDeliveryId, UUID returnDeliveryId) {
}
