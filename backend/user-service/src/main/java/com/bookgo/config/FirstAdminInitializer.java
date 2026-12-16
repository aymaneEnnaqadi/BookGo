package com.bookgo.config;

import java.util.stream.Collectors;

import com.bookgo.dto.RegisterRequest;
import com.bookgo.exception.BusinessException;
import com.bookgo.service.IUserService;
import jakarta.validation.Validator;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.stereotype.Component;

/**
 * Creates the first administrator from the environment. No route can do it, and an existing account is never promoted:
 * anybody could have registered that email before.
 */
@Component
public class FirstAdminInitializer implements ApplicationRunner {

	private static final Logger log = LoggerFactory.getLogger(FirstAdminInitializer.class);

	private final IUserService userService;

	private final Validator validator;

	private final RegisterRequest admin;

	public FirstAdminInitializer(IUserService userService, Validator validator,
			@Value("${bookgo.first-admin.full-name}") String fullName,
			@Value("${bookgo.first-admin.email}") String email, @Value("${bookgo.first-admin.phone}") String phone,
			@Value("${bookgo.first-admin.password}") String password) {
		this.userService = userService;
		this.validator = validator;
		this.admin = new RegisterRequest(fullName, email, phone, password);
	}

	@Override
	public void run(ApplicationArguments args) {
		if (this.admin.email().isEmpty()) {
			return;
		}
		String invalidFields = this.validator.validate(this.admin)
			.stream()
			.map((violation) -> violation.getPropertyPath().toString())
			.distinct()
			.sorted()
			.collect(Collectors.joining(", "));
		if (!invalidFields.isEmpty()) {
			log.error("First administrator not created, invalid ADMIN_* values: {}", invalidFields);
			return;
		}
		try {
			if (this.userService.createFirstAdmin(this.admin)) {
				log.info("First administrator created");
			}
		}
		catch (BusinessException ex) {
			log.error("First administrator not created: {}", ex.getCode());
		}
	}

}
