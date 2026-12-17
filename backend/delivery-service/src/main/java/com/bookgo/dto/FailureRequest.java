package com.bookgo.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

/** Both members can read the reason. */
public record FailureRequest(@NotBlank(message = "Le motif est obligatoire.") @Size(max = 500,
		message = "Le motif ne doit pas dépasser 500 caractères.") String reason) {

	public FailureRequest {
		reason = (reason == null) ? null : reason.strip();
	}

}
