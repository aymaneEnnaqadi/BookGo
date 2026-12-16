package com.bookgo.dto;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

public record UpdateProfileRequest(
		@NotBlank(message = "Le nom est obligatoire.") @Size(max = 120,
				message = "Le nom ne doit pas dépasser 120 caractères.") String fullName,
		@NotNull(message = "L'adresse email est obligatoire.") @Size(max = 254,
				message = "L'adresse email est trop longue.") @Email(regexp = Inputs.EMAIL_PATTERN,
						message = "L'adresse email est invalide.") String email,
		@NotNull(message = "Le numéro de téléphone est obligatoire.") @Pattern(regexp = Inputs.PHONE_PATTERN,
				message = "Le numéro de téléphone est invalide.") String phone) {

	public UpdateProfileRequest {
		fullName = Inputs.text(fullName);
		email = Inputs.email(email);
		phone = Inputs.phone(phone);
	}

}
