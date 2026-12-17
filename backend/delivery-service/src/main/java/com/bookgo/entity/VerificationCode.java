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

/** A code that a member shows to the driver, to prove a handover. It is stored encrypted. */
@Entity
@Table(name = "verification_codes")
public class VerificationCode {

	@Id
	@GeneratedValue(strategy = GenerationType.UUID)
	private UUID id;

	@Column(updatable = false)
	private UUID deliveryId;

	@Column(updatable = false)
	private UUID holderId;

	@Enumerated(EnumType.STRING)
	@Column(updatable = false)
	private CodeOperation operation;

	@Column(updatable = false, columnDefinition = "text")
	private String codeCiphertext;

	private int failedAttempts;

	private Instant usedAt;

	private Instant blockedAt;

	@CreationTimestamp
	@Column(updatable = false)
	private Instant createdAt;

	protected VerificationCode() {
	}

	public VerificationCode(UUID deliveryId, UUID holderId, CodeOperation operation, String codeCiphertext) {
		this.deliveryId = deliveryId;
		this.holderId = holderId;
		this.operation = operation;
		this.codeCiphertext = codeCiphertext;
	}

	public boolean isHeldBy(UUID userId) {
		return this.holderId.equals(userId);
	}

	public boolean isUsed() {
		return this.usedAt != null;
	}

	public String getCodeCiphertext() {
		return this.codeCiphertext;
	}

}
