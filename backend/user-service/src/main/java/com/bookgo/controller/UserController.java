package com.bookgo.controller;

import java.util.UUID;

import com.bookgo.dto.UpdateProfileRequest;
import com.bookgo.dto.UserDto;
import com.bookgo.service.IUserService;
import jakarta.validation.Valid;

import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/users/me")
public class UserController {

	private final IUserService userService;

	public UserController(IUserService userService) {
		this.userService = userService;
	}

	@GetMapping
	UserDto getProfile(@AuthenticationPrincipal Jwt token) {
		return this.userService.getProfile(UUID.fromString(token.getSubject()));
	}

	@PutMapping
	UserDto updateProfile(@AuthenticationPrincipal Jwt token, @Valid @RequestBody UpdateProfileRequest request) {
		return this.userService.updateProfile(UUID.fromString(token.getSubject()), request);
	}

}
