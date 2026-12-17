package com.bookgo.controller;

import java.util.UUID;

import com.bookgo.dto.PricingDto;
import com.bookgo.dto.PricingRequest;
import com.bookgo.service.IPricingService;
import jakarta.validation.Valid;

import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1")
public class PricingController {

	private final IPricingService pricingService;

	public PricingController(IPricingService pricingService) {
		this.pricingService = pricingService;
	}

	@GetMapping("/pricing")
	PricingDto getPricing() {
		return this.pricingService.getPricing();
	}

	@PutMapping("/admin/pricing")
	PricingDto changeMinimumPrice(@AuthenticationPrincipal Jwt token, @Valid @RequestBody PricingRequest request) {
		return this.pricingService.changeMinimumPrice(UUID.fromString(token.getSubject()), request.minimumPrice());
	}

}
