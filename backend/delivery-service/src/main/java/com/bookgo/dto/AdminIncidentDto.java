package com.bookgo.dto;

import java.time.Instant;
import java.util.UUID;

import com.bookgo.entity.IncidentCategory;
import com.bookgo.entity.IncidentStatus;

/**
 * A report seen by an administrator: who wrote it and about which book, read from the deliveries of the borrowing.
 * The names are those kept in the delivery.
 */
public record AdminIncidentDto(UUID id, UUID borrowingId, UUID deliveryId, IncidentCategory category,
		String description, IncidentStatus status, String resolution, Instant createdAt, Instant resolvedAt,
		UUID reporterId, String reporterName, ReporterRole reporterRole, String bookTitle) {

	/** The place of the author in the borrowing. */
	public enum ReporterRole {

		OWNER, BORROWER, DRIVER

	}

}
