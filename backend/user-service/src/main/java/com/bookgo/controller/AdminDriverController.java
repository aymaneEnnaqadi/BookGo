package com.bookgo.controller;

import java.util.UUID;

import com.bookgo.dto.AdminDriverDto;
import com.bookgo.dto.PageDto;
import com.bookgo.dto.ReviewApplicationRequest;
import com.bookgo.entity.ApplicationStatus;
import com.bookgo.service.IDriverService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;

import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/admin/drivers")
public class AdminDriverController {

	private final IDriverService driverService;

	public AdminDriverController(IDriverService driverService) {
		this.driverService = driverService;
	}

	@GetMapping
	PageDto<AdminDriverDto> search(@AuthenticationPrincipal Jwt token,
			@RequestParam(required = false) ApplicationStatus applicationStatus,
			@RequestParam(defaultValue = "0") @Min(0) int page,
			@RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
		return this.driverService.searchApplications(UUID.fromString(token.getSubject()), applicationStatus, page,
				size);
	}

	@PatchMapping("/{id}/status")
	AdminDriverDto review(@AuthenticationPrincipal Jwt token, @PathVariable UUID id,
			@Valid @RequestBody ReviewApplicationRequest request) {
		return this.driverService.review(UUID.fromString(token.getSubject()), id, request);
	}

}
