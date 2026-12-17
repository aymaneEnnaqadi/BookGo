package com.bookgo.controller;

import java.util.Locale;
import java.util.Set;
import java.util.UUID;

import com.bookgo.dto.CodeDto;
import com.bookgo.dto.DeliveryDto;
import com.bookgo.dto.DeliveryRequest;
import com.bookgo.dto.DeliverySummaryDto;
import com.bookgo.dto.DeliveryView;
import com.bookgo.dto.PageDto;
import com.bookgo.entity.CodeOperation;
import com.bookgo.entity.DeliveryScope;
import com.bookgo.entity.DeliveryStatus;
import com.bookgo.service.ICodeService;
import com.bookgo.service.IDeliveryService;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.Pattern;

import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/** The role needed by each route is in SecurityConfig. */
@RestController
@RequestMapping("/api/v1/deliveries")
public class DeliveryController {

	private final IDeliveryService deliveryService;

	private final ICodeService codeService;

	public DeliveryController(IDeliveryService deliveryService, ICodeService codeService) {
		this.deliveryService = deliveryService;
		this.codeService = codeService;
	}

	@PostMapping
	@ResponseStatus(HttpStatus.CREATED)
	DeliveryDto create(@AuthenticationPrincipal Jwt token, @RequestHeader("Idempotency-Key") UUID key,
			@Valid @RequestBody DeliveryRequest request) {
		return this.deliveryService.create(userId(token), key, request);
	}

	@GetMapping
	PageDto<DeliverySummaryDto> search(@AuthenticationPrincipal Jwt token,
			@RequestParam(defaultValue = "member") @Pattern(regexp = "member|driver") String scope,
			@RequestParam(required = false) Set<DeliveryStatus> status,
			@RequestParam(defaultValue = "0") @Min(0) int page,
			@RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
		return this.deliveryService.search(userId(token), DeliveryScope.valueOf(scope.toUpperCase(Locale.ROOT)),
				status, page, size);
	}

	@GetMapping("/available")
	PageDto<DeliverySummaryDto> findAvailable(@AuthenticationPrincipal Jwt token,
			@RequestParam(defaultValue = "0") @Min(0) int page,
			@RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
		return this.deliveryService.findAvailable(userId(token), page, size);
	}

	@GetMapping("/{id}")
	DeliveryView getDelivery(@AuthenticationPrincipal Jwt token, HttpServletRequest request, @PathVariable UUID id) {
		return this.deliveryService.getDelivery(userId(token), request.isUserInRole("ADMIN"),
				request.isUserInRole("DRIVER"), id);
	}

	@PatchMapping("/{id}/accept")
	DeliveryDto accept(@AuthenticationPrincipal Jwt token, @PathVariable UUID id) {
		return this.deliveryService.accept(userId(token), id);
	}

	@PostMapping("/{id}/refuse")
	@ResponseStatus(HttpStatus.NO_CONTENT)
	void refuse(@AuthenticationPrincipal Jwt token, @PathVariable UUID id) {
		this.deliveryService.refuse(userId(token), id);
	}

	@GetMapping("/{id}/code")
	CodeDto getCode(@AuthenticationPrincipal Jwt token, @PathVariable UUID id,
			@RequestParam CodeOperation operation) {
		return this.codeService.getCode(userId(token), id, operation);
	}

	private static UUID userId(Jwt token) {
		return UUID.fromString(token.getSubject());
	}

}
