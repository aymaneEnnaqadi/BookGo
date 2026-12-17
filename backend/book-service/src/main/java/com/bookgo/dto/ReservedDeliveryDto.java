package com.bookgo.dto;

import java.util.UUID;

import com.bookgo.entity.BorrowingStatus;

/** What delivery-service needs to create a delivery. The only DTO that contains the address of the owner. */
public record ReservedDeliveryDto(UUID borrowingId, BorrowingStatus status, String bookTitle, UUID ownerId,
		String ownerName, String ownerAddress, UUID borrowerId, String borrowerName) {
}
