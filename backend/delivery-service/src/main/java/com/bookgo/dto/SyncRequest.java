package com.bookgo.dto;

import java.time.Instant;
import java.util.UUID;

import com.bookgo.entity.DeliveryType;
import com.bookgo.entity.SyncEvent;

/** Sent to book-service after a change of a delivery. */
public record SyncRequest(UUID operationId, UUID deliveryId, DeliveryType type, SyncEvent eventType,
		Instant occurredAt) {
}
