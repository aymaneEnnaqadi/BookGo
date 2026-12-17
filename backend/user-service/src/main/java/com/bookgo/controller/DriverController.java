package com.bookgo.controller;

import java.util.UUID;

import com.bookgo.dto.AvailabilityRequest;
import com.bookgo.dto.DriverApplicationRequest;
import com.bookgo.dto.DriverDto;
import com.bookgo.service.IDriverService;
import jakarta.validation.Valid;

import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

/** The driver profile of the account behind the token. */
@RestController
@RequestMapping("/api/v1/drivers")
public class DriverController {

	private final IDriverService driverService;

	public DriverController(IDriverService driverService) {
		this.driverService = driverService;
	}

	@PostMapping("/apply")
	@ResponseStatus(HttpStatus.CREATED)
	DriverDto apply(@AuthenticationPrincipal Jwt token, @Valid @RequestBody DriverApplicationRequest request) {
		return this.driverService.apply(userId(token), request.vehicleType());
	}

	@GetMapping("/me")
	DriverDto getOwnProfile(@AuthenticationPrincipal Jwt token) {
		return this.driverService.getOwnProfile(userId(token));
	}

	@PatchMapping("/availability")
	DriverDto setAvailability(@AuthenticationPrincipal Jwt token, @Valid @RequestBody AvailabilityRequest request) {
		return this.driverService.setAvailability(userId(token), request.available());
	}

	private static UUID userId(Jwt token) {
		return UUID.fromString(token.getSubject());
	}

}
