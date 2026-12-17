package com.bookgo.service;

import java.util.UUID;

import com.bookgo.dto.AdminDriverDto;
import com.bookgo.dto.DriverDto;
import com.bookgo.dto.DriverEligibilityDto;
import com.bookgo.dto.PageDto;
import com.bookgo.dto.ReviewApplicationRequest;
import com.bookgo.entity.ApplicationStatus;
import com.bookgo.entity.VehicleType;

public interface IDriverService {

	/** First application, or a new one after a refusal. Both use the only profile of the account. */
	DriverDto apply(UUID userId, VehicleType vehicleType);

	DriverDto getOwnProfile(UUID userId);

	DriverDto setAvailability(UUID userId, boolean available);

	/** Approves or refuses a waiting application. An approval adds the DRIVER role. */
	AdminDriverDto review(UUID adminId, UUID driverId, ReviewApplicationRequest request);

	/** The applications to answer first. A null status means all of them. */
	PageDto<AdminDriverDto> searchApplications(UUID adminId, ApplicationStatus status, int page, int size);

	DriverEligibilityDto getEligibility(UUID driverId);

	DriverEligibilityDto getEligibilityByUser(UUID userId);

}
