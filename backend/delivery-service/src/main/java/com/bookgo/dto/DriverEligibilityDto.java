package com.bookgo.dto;

import java.util.UUID;

/** What user-service says about a driver. */
public record DriverEligibilityDto(UUID driverId, UUID userId, boolean approved, boolean available,
		boolean accountActive) {
}
