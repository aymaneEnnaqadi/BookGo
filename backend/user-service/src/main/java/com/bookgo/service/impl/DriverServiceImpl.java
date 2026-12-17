package com.bookgo.service.impl;

import java.util.EnumSet;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;

import com.bookgo.dto.AdminDriverDto;
import com.bookgo.dto.DriverDto;
import com.bookgo.dto.DriverEligibilityDto;
import com.bookgo.dto.PageDto;
import com.bookgo.dto.ReviewApplicationRequest;
import com.bookgo.entity.ApplicationStatus;
import com.bookgo.entity.Driver;
import com.bookgo.entity.User;
import com.bookgo.entity.VehicleType;
import com.bookgo.exception.BusinessException;
import com.bookgo.mapper.DriverMapper;
import com.bookgo.repository.DriverRepository;
import com.bookgo.service.IDriverService;

import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.data.domain.PageRequest;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

/** Every change of an existing profile locks it first, so its status cannot change meanwhile. */
@Service
public class DriverServiceImpl implements IDriverService {

	private final DriverRepository drivers;

	private final DriverMapper mapper;

	private final AccountReader accounts;

	public DriverServiceImpl(DriverRepository drivers, DriverMapper mapper, AccountReader accounts) {
		this.drivers = drivers;
		this.mapper = mapper;
		this.accounts = accounts;
	}

	@Override
	@Transactional
	public DriverDto apply(UUID userId, VehicleType vehicleType) {
		User user = this.accounts.findActive(userId);
		Optional<Driver> previous = this.drivers.findByUserForUpdate(userId);
		if (previous.isEmpty()) {
			return this.mapper.toDto(create(new Driver(user, vehicleType)));
		}
		Driver driver = previous.get();
		if (driver.getApplicationStatus() != ApplicationStatus.REJECTED) {
			throw applicationExists();
		}
		driver.applyAgain(vehicleType);
		return this.mapper.toDto(driver);
	}

	@Override
	@Transactional(readOnly = true)
	public DriverDto getOwnProfile(UUID userId) {
		this.accounts.findActive(userId);
		return this.mapper.toDto(this.drivers.findByUser(userId)
			.orElseThrow(() -> AccountErrors.notFound("Vous n'avez pas encore envoyé de candidature.")));
	}

	@Override
	@Transactional
	public DriverDto setAvailability(UUID userId, boolean available) {
		this.accounts.findActive(userId);
		Driver driver = this.drivers.findByUserForUpdate(userId)
			.filter(Driver::isApproved)
			.orElseThrow(() -> new BusinessException(HttpStatus.FORBIDDEN, "DRIVER_NOT_APPROVED",
					"Votre candidature de livreur n'est pas approuvée."));
		driver.setAvailable(available);
		return this.mapper.toDto(driver);
	}

	@Override
	@Transactional
	public AdminDriverDto review(UUID adminId, UUID driverId, ReviewApplicationRequest request) {
		User admin = this.accounts.findActive(adminId);
		Driver driver = this.drivers.findForUpdate(driverId).orElseThrow(DriverServiceImpl::driverNotFound);
		if (driver.getApplicationStatus() != ApplicationStatus.PENDING) {
			throw new BusinessException(HttpStatus.CONFLICT, "INVALID_APPLICATION_STATE",
					"Cette candidature a déjà reçu une réponse.");
		}
		switch (request.applicationStatus()) {
			case APPROVED -> driver.approve(admin);
			case REJECTED -> driver.reject(admin, request.rejectionReason());
		}
		return this.mapper.toAdminDto(driver);
	}

	@Override
	@Transactional(readOnly = true)
	public PageDto<AdminDriverDto> searchApplications(UUID adminId, ApplicationStatus status, int page, int size) {
		this.accounts.findActive(adminId);
		Set<ApplicationStatus> statuses = (status == null) ? EnumSet.allOf(ApplicationStatus.class)
				: EnumSet.of(status);
		return PageDto.of(this.drivers.search(statuses, PageRequest.of(page, size)).map(this.mapper::toAdminDto));
	}

	@Override
	@Transactional(readOnly = true)
	public DriverEligibilityDto getEligibility(UUID driverId) {
		return this.mapper
			.toEligibilityDto(this.drivers.findWithUser(driverId).orElseThrow(DriverServiceImpl::driverNotFound));
	}

	@Override
	@Transactional(readOnly = true)
	public DriverEligibilityDto getEligibilityByUser(UUID userId) {
		return this.mapper
			.toEligibilityDto(this.drivers.findByUser(userId).orElseThrow(DriverServiceImpl::driverNotFound));
	}

	/** The unique constraint decides, so two simultaneous requests cannot create two profiles. */
	private Driver create(Driver driver) {
		try {
			return this.drivers.saveAndFlush(driver);
		}
		catch (DataIntegrityViolationException ex) {
			if (AccountErrors.violates(ex, "drivers_user_id_key")) {
				throw applicationExists();
			}
			throw ex;
		}
	}

	private static BusinessException applicationExists() {
		return new BusinessException(HttpStatus.CONFLICT, "DRIVER_APPLICATION_EXISTS",
				"Vous avez déjà envoyé une candidature.");
	}

	private static BusinessException driverNotFound() {
		return AccountErrors.notFound("Livreur introuvable.");
	}

}
