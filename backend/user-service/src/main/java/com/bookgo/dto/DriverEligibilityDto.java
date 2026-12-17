package com.bookgo.dto;

import java.util.UUID;

/** What delivery-service checks before it gives a mission to a driver. */
public record DriverEligibilityDto(UUID driverId, UUID userId, boolean approved, boolean available,
		boolean accountActive) {
}
