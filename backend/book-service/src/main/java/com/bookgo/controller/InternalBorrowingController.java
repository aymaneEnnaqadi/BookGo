package com.bookgo.controller;

import java.util.UUID;

import com.bookgo.dto.ReserveDeliveryRequest;
import com.bookgo.dto.ReservedDeliveryDto;
import com.bookgo.dto.SyncRequest;
import com.bookgo.service.IBorrowingDeliveryService;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;
import jakarta.validation.Valid;

import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/** For delivery-service only: the gateway has no route to it. */
@RestController
@RequestMapping("/internal/borrowings/{id}")
@SecurityRequirement(name = "service")
public class InternalBorrowingController {

	private final IBorrowingDeliveryService deliveries;

	public InternalBorrowingController(IBorrowingDeliveryService deliveries) {
		this.deliveries = deliveries;
	}

	@PostMapping("/reserve-delivery")
	ReservedDeliveryDto reserveDelivery(@PathVariable UUID id, @Valid @RequestBody ReserveDeliveryRequest request) {
		return this.deliveries.reserve(id, request);
	}

	@PostMapping("/sync")
	@ResponseStatus(HttpStatus.NO_CONTENT)
	void sync(@PathVariable UUID id, @Valid @RequestBody SyncRequest request) {
		this.deliveries.apply(id, request);
	}

}
