package com.bookgo.controller;

import com.bookgo.dto.AuthDto;
import com.bookgo.dto.LoginRequest;
import com.bookgo.dto.RegisterRequest;
import com.bookgo.dto.UserDto;
import com.bookgo.service.IAuthService;
import com.bookgo.service.IUserService;
import io.swagger.v3.oas.annotations.security.SecurityRequirements;
import jakarta.validation.Valid;

import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/auth")
@SecurityRequirements // No token needed.
public class AuthController {

	private final IUserService userService;

	private final IAuthService authService;

	public AuthController(IUserService userService, IAuthService authService) {
		this.userService = userService;
		this.authService = authService;
	}

	@PostMapping("/register")
	@ResponseStatus(HttpStatus.CREATED)
	UserDto register(@Valid @RequestBody RegisterRequest request) {
		return this.userService.register(request);
	}

	@PostMapping("/login")
	AuthDto login(@Valid @RequestBody LoginRequest request) {
		return this.authService.login(request);
	}

}
