package com.bookgo.dto;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;

import com.bookgo.entity.DeliveryStatus;
import com.bookgo.entity.DeliveryType;
import com.bookgo.entity.PaymentStatus;
import com.fasterxml.jackson.annotation.JsonFormat;

/** A delivery for its participants, its driver and the administrators. It never contains a code. */
public record DeliveryDto(UUID id, UUID borrowingId, DeliveryType type, String bookTitle, UUID senderId,
		String senderName, UUID recipientId, String recipientName, UUID payerId, UUID driverId, String driverName,
		String pickupAddress, String destinationAddress,
		@JsonFormat(shape = JsonFormat.Shape.STRING) BigDecimal minimumPrice,
		@JsonFormat(shape = JsonFormat.Shape.STRING) BigDecimal proposedPrice, String currency, DeliveryStatus status,
		PaymentStatus paymentStatus, Instant createdAt, Instant assignedAt, Instant pickedUpAt, Instant deliveredAt,
		Instant completedAt, String failureReason) implements DeliveryView {
}
