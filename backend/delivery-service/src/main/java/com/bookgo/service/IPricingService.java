package com.bookgo.service;

import java.math.BigDecimal;
import java.util.UUID;

import com.bookgo.dto.PricingDto;

public interface IPricingService {

	PricingDto getPricing();

	/** Changes the next deliveries only: each delivery keeps the minimum of its own confirmation. */
	PricingDto changeMinimumPrice(UUID adminId, BigDecimal minimumPrice);

}
