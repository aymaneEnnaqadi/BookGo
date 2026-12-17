package com.bookgo.service.impl;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.UUID;

import com.bookgo.client.UserClient;
import com.bookgo.dto.PricingDto;
import com.bookgo.entity.PricingConfig;
import com.bookgo.mapper.DeliveryMapper;
import com.bookgo.repository.PricingConfigRepository;
import com.bookgo.service.IPricingService;

import org.springframework.stereotype.Service;

@Service
public class PricingServiceImpl implements IPricingService {

	private final PricingConfigRepository pricing;

	private final DeliveryMapper mapper;

	private final UserClient users;

	public PricingServiceImpl(PricingConfigRepository pricing, DeliveryMapper mapper, UserClient users) {
		this.pricing = pricing;
		this.mapper = mapper;
		this.users = users;
	}

	@Override
	public PricingDto getPricing() {
		return this.mapper.toDto(find());
	}

	@Override
	public PricingDto changeMinimumPrice(UUID adminId, BigDecimal minimumPrice) {
		this.users.getActiveUser(adminId);
		PricingConfig config = find();
		config.changeMinimumPrice(minimumPrice.setScale(2, RoundingMode.UNNECESSARY), adminId);
		return this.mapper.toDto(this.pricing.save(config));
	}

	private PricingConfig find() {
		return this.pricing.findById(PricingConfig.ID).orElseThrow();
	}

}
