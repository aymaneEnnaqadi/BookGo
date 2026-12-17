package com.bookgo.entity;

import java.time.Instant;
import java.util.UUID;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.FetchType;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.OneToOne;
import jakarta.persistence.Table;
import org.hibernate.annotations.CreationTimestamp;
import org.hibernate.annotations.UpdateTimestamp;

/** The driver profile of an account. It starts as an application, which an administrator approves or refuses. */
@Entity
@Table(name = "drivers")
public class Driver {

	@Id
	@GeneratedValue(strategy = GenerationType.UUID)
	private UUID id;

	@OneToOne(fetch = FetchType.LAZY, optional = false)
	@JoinColumn(name = "user_id", updatable = false)
	private User user;

	@Enumerated(EnumType.STRING)
	private VehicleType vehicleType;

	@Enumerated(EnumType.STRING)
	private ApplicationStatus applicationStatus = ApplicationStatus.PENDING;

	private boolean available;

	private String rejectionReason;

	@ManyToOne(fetch = FetchType.LAZY)
	@JoinColumn(name = "reviewed_by")
	private User reviewedBy;

	private Instant reviewedAt;

	@CreationTimestamp
	@Column(updatable = false)
	private Instant createdAt;

	@UpdateTimestamp
	private Instant updatedAt;

	protected Driver() {
	}

	public Driver(User user, VehicleType vehicleType) {
		this.user = user;
		this.vehicleType = vehicleType;
	}

	/** Sends a refused application again. The previous decision is forgotten. */
	public void applyAgain(VehicleType vehicleType) {
		this.vehicleType = vehicleType;
		this.applicationStatus = ApplicationStatus.PENDING;
		this.rejectionReason = null;
		this.reviewedBy = null;
		this.reviewedAt = null;
	}

	/** Also opens the driver space to the account, which stays a member. */
	public void approve(User admin) {
		review(admin, ApplicationStatus.APPROVED, null);
		this.user.getRoles().add(Role.DRIVER);
	}

	public void reject(User admin, String reason) {
		review(admin, ApplicationStatus.REJECTED, reason);
	}

	private void review(User admin, ApplicationStatus decision, String reason) {
		this.applicationStatus = decision;
		this.rejectionReason = reason;
		this.reviewedBy = admin;
		this.reviewedAt = Instant.now();
	}

	public void setAvailable(boolean available) {
		this.available = available;
	}

	public boolean isApproved() {
		return this.applicationStatus == ApplicationStatus.APPROVED;
	}

	public UUID getId() {
		return this.id;
	}

	public User getUser() {
		return this.user;
	}

	public VehicleType getVehicleType() {
		return this.vehicleType;
	}

	public ApplicationStatus getApplicationStatus() {
		return this.applicationStatus;
	}

	public boolean isAvailable() {
		return this.available;
	}

	public String getRejectionReason() {
		return this.rejectionReason;
	}

}
