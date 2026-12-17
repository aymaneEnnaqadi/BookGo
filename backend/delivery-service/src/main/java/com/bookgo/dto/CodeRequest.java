package com.bookgo.dto;

import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;

/** The code that a member showed to the driver. */
public record CodeRequest(@NotNull(message = "Le code est obligatoire.") @Pattern(regexp = "[0-9]{6}",
		message = "Le code doit avoir six chiffres.") String code) {

	/** Without the code, in case somebody logs it. */
	@Override
	public String toString() {
		return "CodeRequest[]";
	}

}
