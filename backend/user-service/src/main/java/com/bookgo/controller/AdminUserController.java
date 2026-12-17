package com.bookgo.controller;

import java.util.UUID;

import com.bookgo.dto.PageDto;
import com.bookgo.dto.UserDto;
import com.bookgo.dto.UserStatusRequest;
import com.bookgo.entity.UserStatus;
import com.bookgo.service.IUserService;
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
@RequestMapping("/api/v1/admin/users")
public class AdminUserController {

	private final IUserService userService;

	public AdminUserController(IUserService userService) {
		this.userService = userService;
	}

	@GetMapping
	PageDto<UserDto> search(@AuthenticationPrincipal Jwt token, @RequestParam(required = false) UserStatus status,
			@RequestParam(defaultValue = "0") @Min(0) int page,
			@RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
		return this.userService.searchUsers(userId(token), status, page, size);
	}

	@PatchMapping("/{id}/status")
	UserDto changeStatus(@AuthenticationPrincipal Jwt token, @PathVariable UUID id,
			@Valid @RequestBody UserStatusRequest request) {
		return this.userService.changeStatus(userId(token), id, request.status());
	}

	private static UUID userId(Jwt token) {
		return UUID.fromString(token.getSubject());
	}

}
