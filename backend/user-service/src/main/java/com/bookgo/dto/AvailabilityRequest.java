package com.bookgo.dto;

import jakarta.validation.constraints.NotNull;

public record AvailabilityRequest(@NotNull(message = "La disponibilité est obligatoire.") Boolean available) {
}
