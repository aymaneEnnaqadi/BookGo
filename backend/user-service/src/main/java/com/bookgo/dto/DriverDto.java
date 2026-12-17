package com.bookgo.dto;

import java.util.UUID;

import com.bookgo.entity.ApplicationStatus;
import com.bookgo.entity.VehicleType;

/** A driver profile, for its owner. rejectionReason is null unless an administrator gave one. */
public record DriverDto(UUID id, UUID userId, VehicleType vehicleType, ApplicationStatus applicationStatus,
		boolean available, String rejectionReason) {
}
