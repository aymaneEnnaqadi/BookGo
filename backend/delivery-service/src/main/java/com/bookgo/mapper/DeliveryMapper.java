package com.bookgo.mapper;

import com.bookgo.dto.DeliveryDto;
import com.bookgo.dto.DeliverySummaryDto;
import com.bookgo.dto.PricingDto;
import com.bookgo.entity.Delivery;
import com.bookgo.entity.PaymentStatus;
import com.bookgo.entity.PricingConfig;

import org.springframework.stereotype.Component;

@Component
public class DeliveryMapper {

	private static final String CURRENCY = "MAD";

	public DeliveryDto toDto(Delivery delivery, PaymentStatus paymentStatus) {
		return new DeliveryDto(delivery.getId(), delivery.getBorrowingId(), delivery.getType(),
				delivery.getBookTitle(), delivery.getSenderId(), delivery.getSenderName(), delivery.getRecipientId(),
				delivery.getRecipientName(), delivery.getPayerId(), delivery.getDriverId(), delivery.getDriverName(),
				delivery.getPickupAddress(), delivery.getDestinationAddress(), delivery.getMinimumPrice(),
				delivery.getProposedPrice(), CURRENCY, delivery.getStatus(), paymentStatus, delivery.getCreatedAt(),
				delivery.getAssignedAt(), delivery.getPickedUpAt(), delivery.getDeliveredAt(),
				delivery.getCompletedAt(), delivery.getFailureReason());
	}

	public DeliverySummaryDto toSummary(Delivery delivery) {
		return new DeliverySummaryDto(delivery.getId(), delivery.getType(), delivery.getProposedPrice(), CURRENCY,
				CityFinder.find(delivery.getPickupAddress()), CityFinder.find(delivery.getDestinationAddress()),
				delivery.getStatus());
	}

	public PricingDto toDto(PricingConfig pricing) {
		return new PricingDto(pricing.getMinimumPrice(), CURRENCY, pricing.getUpdatedAt());
	}

}
