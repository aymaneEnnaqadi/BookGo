package com.bookgo.controller;

import java.util.Set;
import java.util.UUID;

import com.bookgo.dto.DeliveryDto;
import com.bookgo.dto.PageDto;
import com.bookgo.entity.DeliveryStatus;
import com.bookgo.entity.DeliveryType;
import com.bookgo.service.IDeliveryService;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;

import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/** The supervision of the deliveries (A03), without any code. */
@RestController
@RequestMapping("/api/v1/admin/deliveries")
public class AdminDeliveryController {

	private final IDeliveryService deliveryService;

	public AdminDeliveryController(IDeliveryService deliveryService) {
		this.deliveryService = deliveryService;
	}

	@GetMapping
	PageDto<DeliveryDto> search(@AuthenticationPrincipal Jwt token,
			@RequestParam(required = false) Set<DeliveryStatus> status,
			@RequestParam(required = false) DeliveryType type, @RequestParam(defaultValue = "0") @Min(0) int page,
			@RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
		return this.deliveryService.searchAll(UUID.fromString(token.getSubject()), status, type, page, size);
	}

}
