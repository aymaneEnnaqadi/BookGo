package com.bookgo.mapper;

import com.bookgo.dto.AdminDriverDto;
import com.bookgo.dto.DriverDto;
import com.bookgo.dto.DriverEligibilityDto;
import com.bookgo.entity.Driver;
import com.bookgo.entity.User;

import org.springframework.stereotype.Component;

@Component
public class DriverMapper {

	public DriverDto toDto(Driver driver) {
		return new DriverDto(driver.getId(), driver.getUser().getId(), driver.getVehicleType(),
				driver.getApplicationStatus(), driver.isAvailable(), driver.getRejectionReason());
	}

	public AdminDriverDto toAdminDto(Driver driver) {
		User user = driver.getUser();
		return new AdminDriverDto(driver.getId(), user.getId(), driver.getVehicleType(), driver.getApplicationStatus(),
				driver.isAvailable(), driver.getRejectionReason(), user.getFullName(), user.getEmail(),
				user.getPhone());
	}

	public DriverEligibilityDto toEligibilityDto(Driver driver) {
		return new DriverEligibilityDto(driver.getId(), driver.getUser().getId(), driver.isApproved(),
				driver.isAvailable(), driver.getUser().isActive());
	}

}
