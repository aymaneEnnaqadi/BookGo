package com.bookgo.mapper;

import java.util.UUID;

import com.bookgo.dto.AdminIncidentDto;
import com.bookgo.dto.AdminIncidentDto.ReporterRole;
import com.bookgo.dto.IncidentDto;
import com.bookgo.entity.Delivery;
import com.bookgo.entity.Incident;

import org.springframework.stereotype.Component;

@Component
public class IncidentMapper {

	/** delivery is the mission of the report, or else one of its borrowing; null if none is known. */
	public AdminIncidentDto toAdminDto(Incident incident, Delivery delivery) {
		UUID reporter = incident.getReporterId();
		String name = null;
		ReporterRole role = null;
		if (delivery != null) {
			if (reporter.equals(delivery.getSenderId())) {
				name = delivery.getSenderName();
			}
			else if (reporter.equals(delivery.getRecipientId())) {
				name = delivery.getRecipientName();
			}
			else {
				name = delivery.getDriverName();
			}
			// The borrower pays both ways; the other member is the owner.
			role = reporter.equals(delivery.getPayerId()) ? ReporterRole.BORROWER
					: delivery.hasParticipant(reporter) ? ReporterRole.OWNER : ReporterRole.DRIVER;
		}
		return new AdminIncidentDto(incident.getId(), incident.getBorrowingId(), incident.getDeliveryId(),
				incident.getCategory(), incident.getDescription(), incident.getStatus(), incident.getResolution(),
				incident.getCreatedAt(), incident.getResolvedAt(), reporter, name, role,
				(delivery == null) ? null : delivery.getBookTitle());
	}

	public IncidentDto toDto(Incident incident) {
		return new IncidentDto(incident.getId(), incident.getBorrowingId(), incident.getDeliveryId(),
				incident.getCategory(), incident.getDescription(), incident.getStatus(), incident.getResolution(),
				incident.getCreatedAt());
	}

}
