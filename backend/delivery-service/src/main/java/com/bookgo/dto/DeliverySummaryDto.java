package com.bookgo.dto;

import java.math.BigDecimal;
import java.util.UUID;

import com.bookgo.entity.DeliveryStatus;
import com.bookgo.entity.DeliveryType;
import com.fasterxml.jackson.annotation.JsonFormat;

/** A delivery before its assignment, or in a list: no name, contact or precise address. The cities can be null. */
public record DeliverySummaryDto(UUID id, DeliveryType type,
		@JsonFormat(shape = JsonFormat.Shape.STRING) BigDecimal proposedPrice, String currency,
		String pickupCityOrArea, String destinationCityOrArea, DeliveryStatus status) implements DeliveryView {
}
