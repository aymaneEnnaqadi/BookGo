package com.bookgo.entity;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;

import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

/** The single row of the prices, created by the first migration. */
@Entity
@Table(name = "pricing_config")
public class PricingConfig {

	public static final short ID = 1;

	@Id
	private short id;

	private BigDecimal minimumPrice;

	/** Null until an administrator changes the price. */
	private UUID updatedBy;

	private Instant updatedAt;

	protected PricingConfig() {
	}

	public void changeMinimumPrice(BigDecimal minimumPrice, UUID adminId) {
		this.minimumPrice = minimumPrice;
		this.updatedBy = adminId;
		this.updatedAt = Instant.now();
	}

	public BigDecimal getMinimumPrice() {
		return this.minimumPrice;
	}

	public Instant getUpdatedAt() {
		return this.updatedAt;
	}

}
