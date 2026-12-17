package com.bookgo.entity;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Id;
import jakarta.persistence.PostLoad;
import jakarta.persistence.PostPersist;
import jakarta.persistence.Table;
import jakarta.persistence.Transient;
import org.hibernate.annotations.CreationTimestamp;
import org.hibernate.annotations.UpdateTimestamp;

import org.springframework.data.domain.Persistable;

/** The transport of a book, in one way. Its participants, addresses and prices never change after its creation. */
@Entity
@Table(name = "deliveries")
public class Delivery implements Persistable<UUID> {

	@Id
	private UUID id;

	@Column(updatable = false)
	private UUID borrowingId;

	@Enumerated(EnumType.STRING)
	@Column(updatable = false)
	private DeliveryType type;

	@Column(updatable = false)
	private UUID senderId;

	@Column(updatable = false)
	private UUID recipientId;

	@Column(updatable = false)
	private UUID payerId;

	/** The id of a driver profile, not of an account. */
	private UUID driverId;

	@Column(updatable = false)
	private String bookTitle;

	@Column(updatable = false)
	private String senderName;

	@Column(updatable = false)
	private String recipientName;

	private String driverName;

	@Column(updatable = false, columnDefinition = "text")
	private String pickupAddress;

	@Column(updatable = false, columnDefinition = "text")
	private String destinationAddress;

	@Column(updatable = false)
	private BigDecimal minimumPrice;

	@Column(updatable = false)
	private BigDecimal proposedPrice;

	@Enumerated(EnumType.STRING)
	private DeliveryStatus status = DeliveryStatus.PENDING;

	private Instant assignedAt;

	private Instant pickedUpAt;

	private Instant deliveredAt;

	private Instant completedAt;

	@Column(columnDefinition = "text")
	private String failureReason;

	@CreationTimestamp
	@Column(updatable = false)
	private Instant createdAt;

	@UpdateTimestamp
	private Instant updatedAt;

	/** The id is known before the row: without this, Spring Data would update instead of insert. */
	@Transient
	private boolean isNew;

	protected Delivery() {
	}

	/** The borrower pays, in both ways. */
	public Delivery(UUID id, UUID borrowingId, DeliveryType type, String bookTitle, Participant owner,
			Participant borrower, BigDecimal minimumPrice, BigDecimal proposedPrice) {
		Participant sender = (type == DeliveryType.OUTBOUND) ? owner : borrower;
		Participant recipient = (type == DeliveryType.OUTBOUND) ? borrower : owner;
		this.id = id;
		this.borrowingId = borrowingId;
		this.type = type;
		this.bookTitle = bookTitle;
		this.senderId = sender.id();
		this.senderName = sender.name();
		this.pickupAddress = sender.address();
		this.recipientId = recipient.id();
		this.recipientName = recipient.name();
		this.destinationAddress = recipient.address();
		this.payerId = borrower.id();
		this.minimumPrice = minimumPrice;
		this.proposedPrice = proposedPrice;
		this.isNew = true;
	}

	/** A member and where the driver meets them. */
	public record Participant(UUID id, String name, String address) {
	}

	@PostPersist
	@PostLoad
	void markStored() {
		this.isNew = false;
	}

	@Override
	public boolean isNew() {
		return this.isNew;
	}

	public boolean hasParticipant(UUID userId) {
		return this.senderId.equals(userId) || this.recipientId.equals(userId);
	}

	public void pickUp(Instant now) {
		this.status = DeliveryStatus.PICKED_UP;
		this.pickedUpAt = now;
	}

	public void start() {
		this.status = DeliveryStatus.IN_TRANSIT;
	}

	public void deliver(Instant now) {
		this.status = DeliveryStatus.DELIVERED;
		this.deliveredAt = now;
	}

	public void complete(Instant now) {
		this.status = DeliveryStatus.COMPLETED;
		this.completedAt = now;
	}

	/** The times already there keep the last proven step. */
	public void fail(String reason) {
		this.status = DeliveryStatus.FAILED;
		this.failureReason = reason;
	}

	/** Only before a driver accepts. */
	public void cancel() {
		this.status = DeliveryStatus.CANCELLED;
	}

	/** The address given by the borrower, who organises the delivery. */
	public String getBorrowerAddress() {
		return (this.type == DeliveryType.OUTBOUND) ? this.destinationAddress : this.pickupAddress;
	}

	@Override
	public UUID getId() {
		return this.id;
	}

	public UUID getBorrowingId() {
		return this.borrowingId;
	}

	public DeliveryType getType() {
		return this.type;
	}

	public UUID getSenderId() {
		return this.senderId;
	}

	public UUID getRecipientId() {
		return this.recipientId;
	}

	public UUID getPayerId() {
		return this.payerId;
	}

	public UUID getDriverId() {
		return this.driverId;
	}

	public String getBookTitle() {
		return this.bookTitle;
	}

	public String getSenderName() {
		return this.senderName;
	}

	public String getRecipientName() {
		return this.recipientName;
	}

	public String getDriverName() {
		return this.driverName;
	}

	public String getPickupAddress() {
		return this.pickupAddress;
	}

	public String getDestinationAddress() {
		return this.destinationAddress;
	}

	public BigDecimal getMinimumPrice() {
		return this.minimumPrice;
	}

	public BigDecimal getProposedPrice() {
		return this.proposedPrice;
	}

	public DeliveryStatus getStatus() {
		return this.status;
	}

	public Instant getCreatedAt() {
		return this.createdAt;
	}

	public Instant getAssignedAt() {
		return this.assignedAt;
	}

	public Instant getPickedUpAt() {
		return this.pickedUpAt;
	}

	public Instant getDeliveredAt() {
		return this.deliveredAt;
	}

	public Instant getCompletedAt() {
		return this.completedAt;
	}

	public String getFailureReason() {
		return this.failureReason;
	}

}
