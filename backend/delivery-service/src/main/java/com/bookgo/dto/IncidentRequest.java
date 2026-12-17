package com.bookgo.dto;

import java.util.UUID;

import com.bookgo.entity.IncidentCategory;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

/** deliveryId is null when the problem concerns the borrowing only. */
public record IncidentRequest(@NotNull(message = "L'emprunt est obligatoire.") UUID borrowingId, UUID deliveryId,
		@NotNull(message = "Le motif est obligatoire.") IncidentCategory category,
		@NotBlank(message = "La description est obligatoire.") @Size(max = 1000,
				message = "La description ne doit pas dépasser 1000 caractères.") String description) {

	public IncidentRequest {
		description = (description == null) ? null : description.strip();
	}

}
