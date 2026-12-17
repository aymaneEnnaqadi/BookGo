package com.bookgo.dto;

import java.math.BigDecimal;
import java.time.Instant;

import com.fasterxml.jackson.annotation.JsonFormat;

/** Amounts are strings in JSON ("10.00"), because a JSON number can lose cents. */
public record PricingDto(@JsonFormat(shape = JsonFormat.Shape.STRING) BigDecimal minimumPrice, String currency,
		Instant updatedAt) {
}
