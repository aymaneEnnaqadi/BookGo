package com.bookgo.validation;

import java.lang.annotation.ElementType;
import java.lang.annotation.Retention;
import java.lang.annotation.RetentionPolicy;
import java.lang.annotation.Target;
import java.nio.charset.StandardCharsets;

import jakarta.validation.Constraint;
import jakarta.validation.ConstraintValidator;
import jakarta.validation.ConstraintValidatorContext;
import jakarta.validation.Payload;

/** At least 8 characters, and at most 72 bytes: BCrypt accepts no more, and an accented letter takes two. */
@Target({ ElementType.FIELD, ElementType.PARAMETER })
@Retention(RetentionPolicy.RUNTIME)
@Constraint(validatedBy = ValidPassword.Validator.class)
public @interface ValidPassword {

	String message() default "Le mot de passe doit contenir entre 8 et 72 caractères.";

	Class<?>[] groups() default {};

	Class<? extends Payload>[] payload() default {};

	class Validator implements ConstraintValidator<ValidPassword, String> {

		@Override
		public boolean isValid(String password, ConstraintValidatorContext context) {
			return password == null || (password.strip().length() >= 8
					&& password.getBytes(StandardCharsets.UTF_8).length <= 72);
		}

	}

}
