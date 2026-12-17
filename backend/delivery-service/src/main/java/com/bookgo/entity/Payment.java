package com.bookgo.entity;

import java.math.BigDecimal;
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

/** The simulated cash payment of a delivery. Its amount is the confirmed price. */
@Entity
@Table(name = "payments")
public class Payment {

	@Id
	@GeneratedValue(strategy = GenerationType.UUID)
	private UUID id;

	@Column(updatable = false)
	private UUID deliveryId;

	@Column(updatable = false)
	private BigDecimal amount;

	@Enumerated(EnumType.STRING)
	private PaymentStatus status = PaymentStatus.PENDING;

	private Instant paidAt;

	@CreationTimestamp
	@Column(updatable = false)
	private Instant createdAt;

	protected Payment() {
	}

	public Payment(UUID deliveryId, BigDecimal amount) {
		this.deliveryId = deliveryId;
		this.amount = amount;
	}

	public void pay(Instant now) {
		this.status = PaymentStatus.PAID;
		this.paidAt = now;
	}

	public UUID getDeliveryId() {
		return this.deliveryId;
	}

	public PaymentStatus getStatus() {
		return this.status;
	}

}
