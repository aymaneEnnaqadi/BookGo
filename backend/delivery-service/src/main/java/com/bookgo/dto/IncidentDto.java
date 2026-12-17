package com.bookgo.dto;

import java.time.Instant;
import java.util.UUID;

import com.bookgo.entity.IncidentCategory;
import com.bookgo.entity.IncidentStatus;

/** The resolution is the answer of an administrator. */
public record IncidentDto(UUID id, UUID borrowingId, UUID deliveryId, IncidentCategory category, String description,
		IncidentStatus status, String resolution, Instant createdAt) {
}
