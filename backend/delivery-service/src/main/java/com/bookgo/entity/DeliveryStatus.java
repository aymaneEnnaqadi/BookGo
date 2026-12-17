package com.bookgo.entity;

public enum DeliveryStatus {

	/** Waits for a driver. */
	PENDING,
	/** A driver is going to collect the book. */
	ASSIGNED, PICKED_UP, IN_TRANSIT,
	/** The recipient has the book. The payment can still be missing. */
	DELIVERED, COMPLETED, CANCELLED, FAILED

}
