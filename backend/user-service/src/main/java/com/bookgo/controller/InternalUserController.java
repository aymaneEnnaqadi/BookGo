package com.bookgo.controller;

import java.util.UUID;

import com.bookgo.dto.InternalUserDto;
import com.bookgo.service.IUserService;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/** For the other services only: the gateway has no route to it. */
@RestController
@RequestMapping("/internal/users")
@SecurityRequirement(name = "service")
public class InternalUserController {

	private final IUserService userService;

	public InternalUserController(IUserService userService) {
		this.userService = userService;
	}

	@GetMapping("/{id}")
	InternalUserDto getUser(@PathVariable UUID id) {
		return this.userService.getInternalUser(id);
	}

}
