package com.bookgo.dto;

import java.util.UUID;

import com.bookgo.entity.DeliveryType;

/** Sent to book-service before a delivery is created. */
public record ReserveDeliveryRequest(UUID deliveryId, DeliveryType type, UUID borrowerId) {
}
