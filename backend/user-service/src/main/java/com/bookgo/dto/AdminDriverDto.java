package com.bookgo.dto;

import java.util.UUID;

import com.bookgo.entity.ApplicationStatus;
import com.bookgo.entity.VehicleType;

/** A driver profile with the contacts of the candidate, for the administrators only. */
public record AdminDriverDto(UUID id, UUID userId, VehicleType vehicleType, ApplicationStatus applicationStatus,
		boolean available, String rejectionReason, String fullName, String email, String phone) {
}
