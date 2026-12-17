package com.bookgo.entity;

import java.time.Duration;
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
import org.hibernate.annotations.JdbcTypeCode;
import org.hibernate.type.SqlTypes;

/** A change that book-service must know about. It is kept until book-service answers. */
@Entity
@Table(name = "pending_sync")
public class PendingSync {

	private static final Duration LONGEST_DELAY = Duration.ofMinutes(5);

	/** Also the id of the operation for book-service. */
	@Id
	@GeneratedValue(strategy = GenerationType.UUID)
	private UUID id;

	@Column(updatable = false)
	private UUID deliveryId;

	@Enumerated(EnumType.STRING)
	@Column(updatable = false)
	private SyncEvent eventType;

	@JdbcTypeCode(SqlTypes.JSON)
	@Column(updatable = false)
	private Payload payload;

	@Enumerated(EnumType.STRING)
	private SyncStatus status = SyncStatus.PENDING;

	private int attempts;

	private Instant nextRetryAt;

	private Instant processedAt;

	@Column(updatable = false)
	private Instant createdAt;

	protected PendingSync() {
	}

	public PendingSync(Delivery delivery, SyncEvent eventType) {
		Instant now = Instant.now();
		this.deliveryId = delivery.getId();
		this.eventType = eventType;
		this.payload = new Payload(delivery.getBorrowingId(), delivery.getType(), now);
		this.nextRetryAt = now;
		this.createdAt = now;
	}

	/** Neither an address nor a code: only what book-service needs. */
	public record Payload(UUID borrowingId, DeliveryType type, Instant occurredAt) {
	}

	public void succeed() {
		end(SyncStatus.PROCESSED);
		this.processedAt = Instant.now();
	}

	/** Another try would give the same refusal. */
	public void fail() {
		end(SyncStatus.FAILED);
	}

	private void end(SyncStatus result) {
		this.status = result;
		this.attempts++;
		this.nextRetryAt = null;
	}

	/** Waits twice as long after each failure: 10 s, 20 s, 40 s... up to 5 minutes. */
	public void retryLater() {
		Duration delay = Duration.ofSeconds(10L << Math.min(this.attempts, 10));
		this.attempts++;
		this.nextRetryAt = Instant.now().plus((delay.compareTo(LONGEST_DELAY) < 0) ? delay : LONGEST_DELAY);
	}

	public UUID getId() {
		return this.id;
	}

	public UUID getDeliveryId() {
		return this.deliveryId;
	}

	public SyncEvent getEventType() {
		return this.eventType;
	}

	public Payload getPayload() {
		return this.payload;
	}

	public SyncStatus getStatus() {
		return this.status;
	}

}
