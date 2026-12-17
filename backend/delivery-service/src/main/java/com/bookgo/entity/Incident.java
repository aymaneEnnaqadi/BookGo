package com.bookgo.entity;

import java.time.Instant;
import java.util.UUID;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import org.hibernate.annotations.CreationTimestamp;

/** A problem told to the administrators. It changes neither the delivery nor the borrowing. */
@Entity
@Table(name = "incidents")
public class Incident {

	@Id
	@GeneratedValue(strategy = GenerationType.UUID)
	private UUID id;

	@Column(updatable = false)
	private UUID borrowingId;

	/** Null when the problem concerns the borrowing only. */
	@Column(updatable = false)
	private UUID deliveryId;

	@Column(updatable = false)
	private UUID reporterId;

	@Enumerated(EnumType.STRING)
	@Column(updatable = false)
	private IncidentCategory category;

	@Column(updatable = false, columnDefinition = "text")
	private String description;

	@Enumerated(EnumType.STRING)
	private IncidentStatus status = IncidentStatus.OPEN;

	/** Written by an administrator. */
	@Column(columnDefinition = "text")
	private String resolution;

	private UUID resolvedBy;

	private Instant resolvedAt;

	@CreationTimestamp
	@Column(updatable = false)
	private Instant createdAt;

	protected Incident() {
	}

	public Incident(UUID borrowingId, UUID deliveryId, UUID reporterId, IncidentCategory category,
			String description) {
		this.borrowingId = borrowingId;
		this.deliveryId = deliveryId;
		this.reporterId = reporterId;
		this.category = category;
		this.description = description;
	}

	/** Only once: the answer stays as the administrator wrote it. */
	public void resolve(UUID adminId, String resolution, Instant now) {
		this.status = IncidentStatus.RESOLVED;
		this.resolution = resolution;
		this.resolvedBy = adminId;
		this.resolvedAt = now;
	}

	public boolean isOpen() {
		return this.status == IncidentStatus.OPEN;
	}

	public UUID getId() {
		return this.id;
	}

	public UUID getBorrowingId() {
		return this.borrowingId;
	}

	public UUID getDeliveryId() {
		return this.deliveryId;
	}

	public UUID getReporterId() {
		return this.reporterId;
	}

	public IncidentCategory getCategory() {
		return this.category;
	}

	public String getDescription() {
		return this.description;
	}

	public IncidentStatus getStatus() {
		return this.status;
	}

	public String getResolution() {
		return this.resolution;
	}

	public Instant getCreatedAt() {
		return this.createdAt;
	}

	public Instant getResolvedAt() {
		return this.resolvedAt;
	}

}
