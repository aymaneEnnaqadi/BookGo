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
import jakarta.persistence.Table;
import org.hibernate.annotations.CreationTimestamp;
import org.hibernate.annotations.UpdateTimestamp;

/** A request for a book, then its loan. It changes only while its book is locked. */
@Entity
@Table(name = "borrowings")
public class Borrowing {

	@Id
	@GeneratedValue(strategy = GenerationType.UUID)
	private UUID id;

	@ManyToOne(fetch = FetchType.LAZY, optional = false)
	@JoinColumn(name = "book_id", updatable = false)
	private Book book;

	@Column(updatable = false)
	private UUID ownerId;

	@Column(updatable = false)
	private UUID borrowerId;

	@Column(updatable = false)
	private String borrowerName;

	@Enumerated(EnumType.STRING)
	private BorrowingStatus status = BorrowingStatus.PENDING;

	/** Private: for delivery-service only. */
	@Column(columnDefinition = "text")
	private String ownerPickupAddress;

	private UUID outboundDeliveryId;

	private UUID returnDeliveryId;

	private Instant acceptedAt;

	private Instant borrowedAt;

	private Instant returnedAt;

	@CreationTimestamp
	@Column(updatable = false)
	private Instant createdAt;

	@UpdateTimestamp
	private Instant updatedAt;

	protected Borrowing() {
	}

	public Borrowing(Book book, UUID borrowerId, String borrowerName) {
		this.book = book;
		this.ownerId = book.getOwnerId();
		this.borrowerId = borrowerId;
		this.borrowerName = borrowerName;
	}

	public void accept(String ownerPickupAddress) {
		this.status = BorrowingStatus.ACCEPTED;
		this.ownerPickupAddress = ownerPickupAddress;
		this.acceptedAt = Instant.now();
	}

	public void reject() {
		this.status = BorrowingStatus.REJECTED;
	}

	public void cancel() {
		this.status = BorrowingStatus.CANCELLED;
	}

	/** Keeps the place of a delivery that delivery-service is about to create. */
	public void linkDelivery(DeliveryType type, UUID deliveryId) {
		switch (type) {
			case OUTBOUND -> this.outboundDeliveryId = deliveryId;
			case RETURN -> this.returnDeliveryId = deliveryId;
		}
	}

	public void unlinkDelivery(DeliveryType type) {
		linkDelivery(type, null);
	}

	/** The borrower has the book. */
	public void receive(Instant receivedAt) {
		this.status = BorrowingStatus.BORROWED;
		this.borrowedAt = receivedAt;
		this.book.lend();
	}

	public void startReturn() {
		this.status = BorrowingStatus.RETURNING;
	}

	public void cancelReturn() {
		this.status = BorrowingStatus.BORROWED;
		unlinkDelivery(DeliveryType.RETURN);
	}

	/** The owner has the book again. */
	public void complete(Instant receivedAt) {
		this.status = BorrowingStatus.COMPLETED;
		this.returnedAt = receivedAt;
		this.book.release();
	}

	/** Null when there is none, or when it was cancelled. */
	public UUID getDeliveryId(DeliveryType type) {
		return (type == DeliveryType.OUTBOUND) ? this.outboundDeliveryId : this.returnDeliveryId;
	}

	public boolean isOwnedBy(UUID userId) {
		return this.ownerId.equals(userId);
	}

	public boolean isBorrowedBy(UUID userId) {
		return this.borrowerId.equals(userId);
	}

	public UUID getId() {
		return this.id;
	}

	public Book getBook() {
		return this.book;
	}

	public UUID getOwnerId() {
		return this.ownerId;
	}

	public UUID getBorrowerId() {
		return this.borrowerId;
	}

	public String getBorrowerName() {
		return this.borrowerName;
	}

	public BorrowingStatus getStatus() {
		return this.status;
	}

	public String getOwnerPickupAddress() {
		return this.ownerPickupAddress;
	}

	public UUID getOutboundDeliveryId() {
		return this.outboundDeliveryId;
	}

	public UUID getReturnDeliveryId() {
		return this.returnDeliveryId;
	}

	public Instant getAcceptedAt() {
		return this.acceptedAt;
	}

	public Instant getBorrowedAt() {
		return this.borrowedAt;
	}

	public Instant getReturnedAt() {
		return this.returnedAt;
	}

	public Instant getCreatedAt() {
		return this.createdAt;
	}

}
