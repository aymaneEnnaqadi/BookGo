package com.bookgo.entity;

/** What delivery-service tells about a delivery. */
public enum DeliveryEvent {

	DELIVERY_CREATED,
	/** The borrower has received the book, proved by a code. */
	OUTBOUND_RECEIVED,
	/** The owner has received the book, proved by a code. */
	RETURN_RECEIVED, DELIVERY_CANCELLED

}
