package com.bookgo.dto;

import java.util.UUID;

/** What book-service says about the borrowing of a future delivery. */
public record ReservedDeliveryDto(UUID borrowingId, String bookTitle, UUID ownerId, String ownerName,
		String ownerAddress, UUID borrowerId, String borrowerName) {
}
