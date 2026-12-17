package com.bookgo.controller;

import java.util.UUID;

import com.bookgo.dto.DriverEligibilityDto;
import com.bookgo.service.IDriverService;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/** For the other services only: the gateway has no route to it. */
@RestController
@RequestMapping("/internal/drivers")
@SecurityRequirement(name = "service")
public class InternalDriverController {

	private final IDriverService driverService;

	public InternalDriverController(IDriverService driverService) {
		this.driverService = driverService;
	}

	@GetMapping("/{id}/eligibility")
	DriverEligibilityDto getEligibility(@PathVariable UUID id) {
		return this.driverService.getEligibility(id);
	}

	@GetMapping("/by-user/{userId}/eligibility")
	DriverEligibilityDto getEligibilityByUser(@PathVariable UUID userId) {
		return this.driverService.getEligibilityByUser(userId);
	}

}
