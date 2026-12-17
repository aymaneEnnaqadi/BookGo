package com.bookgo.mapper;

import com.bookgo.dto.IncidentDto;
import com.bookgo.entity.Incident;

import org.springframework.stereotype.Component;

@Component
public class IncidentMapper {

	public IncidentDto toDto(Incident incident) {
		return new IncidentDto(incident.getId(), incident.getBorrowingId(), incident.getDeliveryId(),
				incident.getCategory(), incident.getDescription(), incident.getStatus(), incident.getResolution(),
				incident.getCreatedAt());
	}

}
