package com.bookgo.service.impl;

import java.util.List;
import java.util.Objects;
import java.util.UUID;

import com.bookgo.client.UserClient;
import com.bookgo.dto.DriverEligibilityDto;
import com.bookgo.dto.IncidentDto;
import com.bookgo.dto.IncidentRequest;
import com.bookgo.dto.PageDto;
import com.bookgo.entity.Delivery;
import com.bookgo.entity.Incident;
import com.bookgo.exception.BusinessException;
import com.bookgo.mapper.IncidentMapper;
import com.bookgo.repository.DeliveryRepository;
import com.bookgo.repository.IncidentRepository;
import com.bookgo.service.IIncidentService;

import org.springframework.data.domain.PageRequest;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;

/**
 * A problem is told after the assignment of a driver, so this service already knows the members of the borrowing. A
 * suspended account can report one: it can still have the book.
 */
@Service
public class IncidentServiceImpl implements IIncidentService {

	private final IncidentRepository incidents;

	private final DeliveryRepository deliveries;

	private final IncidentMapper mapper;

	private final UserClient users;

	public IncidentServiceImpl(IncidentRepository incidents, DeliveryRepository deliveries, IncidentMapper mapper,
			UserClient users) {
		this.incidents = incidents;
		this.deliveries = deliveries;
		this.mapper = mapper;
		this.users = users;
	}

	@Override
	public IncidentDto report(UUID userId, boolean isDriver, IncidentRequest request) {
		requireConcerned(userId, isDriver, request);
		// The same text again is a request whose answer was lost.
		Incident incident = this.incidents.findOpen(userId, request.borrowingId())
			.stream()
			.filter((open) -> Objects.equals(open.getDeliveryId(), request.deliveryId())
					&& open.getCategory() == request.category()
					&& open.getDescription().equals(request.description()))
			.findFirst()
			.orElseGet(() -> this.incidents.saveAndFlush(new Incident(request.borrowingId(), request.deliveryId(),
					userId, request.category(), request.description())));
		return this.mapper.toDto(incident);
	}

	private void requireConcerned(UUID userId, boolean isDriver, IncidentRequest request) {
		UUID deliveryId = request.deliveryId();
		List<Delivery> concerned = this.deliveries.findByBorrowingId(request.borrowingId())
			.stream()
			.filter((delivery) -> deliveryId == null || deliveryId.equals(delivery.getId()))
			.toList();
		if (concerned.stream().noneMatch((delivery) -> delivery.hasParticipant(userId))
				&& !(isDriver && deliveryId != null && isTransportedBy(userId, concerned))) {
			throw new BusinessException(HttpStatus.NOT_FOUND, "NOT_FOUND",
					(deliveryId == null) ? "Cet emprunt est introuvable." : "Cette livraison est introuvable.");
		}
		if (concerned.stream().allMatch((delivery) -> delivery.getDriverId() == null)) {
			throw new BusinessException(HttpStatus.CONFLICT, "INVALID_DELIVERY_STATE",
					"Aucun livreur n'a encore accepté. Vous pourrez signaler un problème ensuite.");
		}
	}

	private boolean isTransportedBy(UUID userId, List<Delivery> concerned) {
		return !concerned.isEmpty() && this.users.findDriver(userId)
			.map(DriverEligibilityDto::driverId)
			.filter((driverId) -> driverId.equals(concerned.getFirst().getDriverId()))
			.isPresent();
	}

	@Override
	public PageDto<IncidentDto> search(UUID userId, UUID borrowingId, int page, int size) {
		return PageDto.of(this.incidents.searchByReporter(userId, borrowingId, PageRequest.of(page, size))
			.map(this.mapper::toDto));
	}

}
