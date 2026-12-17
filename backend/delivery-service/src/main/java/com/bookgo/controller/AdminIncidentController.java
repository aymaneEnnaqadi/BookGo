package com.bookgo.controller;

import java.util.UUID;

import com.bookgo.dto.AdminIncidentDto;
import com.bookgo.dto.PageDto;
import com.bookgo.dto.ResolveIncidentRequest;
import com.bookgo.entity.IncidentStatus;
import com.bookgo.service.IIncidentService;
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

/** The reports seen and answered by an administrator (A05). */
@RestController
@RequestMapping("/api/v1/admin/incidents")
public class AdminIncidentController {

	private final IIncidentService incidentService;

	public AdminIncidentController(IIncidentService incidentService) {
		this.incidentService = incidentService;
	}

	@GetMapping
	PageDto<AdminIncidentDto> search(@AuthenticationPrincipal Jwt token,
			@RequestParam(required = false) IncidentStatus status, @RequestParam(defaultValue = "0") @Min(0) int page,
			@RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
		return this.incidentService.searchAll(userId(token), status, page, size);
	}

	@PatchMapping("/{id}/resolve")
	AdminIncidentDto resolve(@AuthenticationPrincipal Jwt token, @PathVariable UUID id,
			@Valid @RequestBody ResolveIncidentRequest request) {
		return this.incidentService.resolve(userId(token), id, request.resolution());
	}

	private static UUID userId(Jwt token) {
		return UUID.fromString(token.getSubject());
	}

}
