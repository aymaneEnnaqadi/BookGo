package com.bookgo.controller;

import java.util.UUID;

import com.bookgo.dto.AdminDriverDto;
import com.bookgo.dto.ReviewApplicationRequest;
import com.bookgo.service.IDriverService;
import jakarta.validation.Valid;

import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/admin/drivers")
public class AdminDriverController {

	private final IDriverService driverService;

	public AdminDriverController(IDriverService driverService) {
		this.driverService = driverService;
	}

	@PatchMapping("/{id}/status")
	AdminDriverDto review(@AuthenticationPrincipal Jwt token, @PathVariable UUID id,
			@Valid @RequestBody ReviewApplicationRequest request) {
		return this.driverService.review(UUID.fromString(token.getSubject()), id, request);
	}

}
