package com.bookgo.dto;

import java.math.BigDecimal;

import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Digits;
import jakarta.validation.constraints.NotNull;

public record PricingRequest(
		@NotNull(message = "Le prix minimum est obligatoire.") @DecimalMin(value = "0",
				message = "Le prix minimum ne peut pas être négatif.") @Digits(integer = 8, fraction = 2,
						message = "Le prix doit avoir deux décimales au maximum.") BigDecimal minimumPrice) {
}
