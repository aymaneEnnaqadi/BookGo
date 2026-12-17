package com.bookgo.dto;

import com.bookgo.entity.VehicleType;
import jakarta.validation.constraints.NotNull;

public record DriverApplicationRequest(
		@NotNull(message = "Choisissez votre moyen de transport.") VehicleType vehicleType) {
}
