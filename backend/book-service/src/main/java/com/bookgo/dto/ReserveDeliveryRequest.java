package com.bookgo.dto;

import java.util.UUID;

import com.bookgo.entity.DeliveryType;
import jakarta.validation.constraints.NotNull;

/** borrowerId is the member who organises the delivery, read from the token by delivery-service. */
public record ReserveDeliveryRequest(@NotNull UUID deliveryId, @NotNull DeliveryType type, @NotNull UUID borrowerId) {
}
