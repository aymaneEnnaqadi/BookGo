package com.bookgo.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

/** The answer of an administrator, which the author reads in M10. */
public record ResolveIncidentRequest(@NotBlank(message = "La réponse est obligatoire.") @Size(max = 1000,
		message = "La réponse ne doit pas dépasser 1000 caractères.") String resolution) {

	public ResolveIncidentRequest {
		resolution = (resolution == null) ? null : resolution.strip();
	}

}
