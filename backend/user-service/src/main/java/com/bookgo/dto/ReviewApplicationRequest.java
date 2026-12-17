package com.bookgo.dto;

import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

/** The decision of an administrator. The reason is optional, and ignored for an approval. */
public record ReviewApplicationRequest(
		@NotNull(message = "La décision est obligatoire.") Decision applicationStatus,
		@Size(max = 500, message = "Le motif ne doit pas dépasser 500 caractères.") String rejectionReason) {

	public ReviewApplicationRequest {
		rejectionReason = Inputs.optionalText(rejectionReason);
	}

	/** An application never goes back to PENDING by a decision. */
	public enum Decision {

		APPROVED, REJECTED

	}

}
