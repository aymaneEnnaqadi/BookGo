package com.bookgo.dto;

import java.math.BigDecimal;
import java.util.UUID;

import com.bookgo.entity.DeliveryType;
import jakarta.validation.constraints.Digits;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

/** The participants and the payer are not here: the server finds them. */
public record DeliveryRequest(@NotNull(message = "L'emprunt est obligatoire.") UUID borrowingId,
		@NotNull(message = "Le type de livraison est obligatoire.") DeliveryType type,
		@NotBlank(message = "Votre adresse est obligatoire.") @Size(max = 300,
				message = "L'adresse ne doit pas dépasser 300 caractères.") String borrowerAddress,
		@NotNull(message = "Le prix est obligatoire.") @Digits(integer = 8, fraction = 2,
				message = "Le prix doit avoir deux décimales au maximum.") BigDecimal proposedPrice) {

	public DeliveryRequest {
		borrowerAddress = (borrowerAddress == null) ? null : borrowerAddress.strip();
	}

}
