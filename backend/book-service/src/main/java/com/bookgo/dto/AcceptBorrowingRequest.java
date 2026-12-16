package com.bookgo.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

/** Where the driver will collect the book. */
public record AcceptBorrowingRequest(@NotBlank(message = "L'adresse de collecte est obligatoire.") @Size(max = 300,
		message = "L'adresse ne doit pas dépasser 300 caractères.") String ownerPickupAddress) {

	public AcceptBorrowingRequest {
		ownerPickupAddress = (ownerPickupAddress == null) ? null : ownerPickupAddress.strip();
	}

}
