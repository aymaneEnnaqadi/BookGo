package com.bookgo.dto;

import java.time.Instant;
import java.util.UUID;

import com.bookgo.entity.DeliveryEvent;
import com.bookgo.entity.DeliveryType;
import jakarta.validation.constraints.NotNull;

/** Something that happened to a delivery. The same operation can arrive several times. */
public record SyncRequest(@NotNull UUID operationId, @NotNull UUID deliveryId, @NotNull DeliveryType type,
		@NotNull DeliveryEvent eventType, @NotNull Instant occurredAt) {
}
