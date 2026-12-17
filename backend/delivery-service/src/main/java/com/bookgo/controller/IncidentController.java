package com.bookgo.controller;

import java.util.UUID;

import com.bookgo.dto.IncidentDto;
import com.bookgo.dto.IncidentRequest;
import com.bookgo.dto.PageDto;
import com.bookgo.service.IIncidentService;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;

import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/incidents")
public class IncidentController {

	private final IIncidentService incidentService;

	public IncidentController(IIncidentService incidentService) {
		this.incidentService = incidentService;
	}

	@PostMapping
	@ResponseStatus(HttpStatus.CREATED)
	IncidentDto report(@AuthenticationPrincipal Jwt token, HttpServletRequest request,
			@Valid @RequestBody IncidentRequest incident) {
		return this.incidentService.report(userId(token), request.isUserInRole("DRIVER"), incident);
	}

	@GetMapping
	PageDto<IncidentDto> search(@AuthenticationPrincipal Jwt token, @RequestParam(required = false) UUID borrowingId,
			@RequestParam(defaultValue = "0") @Min(0) int page,
			@RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
		return this.incidentService.search(userId(token), borrowingId, page, size);
	}

	private static UUID userId(Jwt token) {
		return UUID.fromString(token.getSubject());
	}

}
