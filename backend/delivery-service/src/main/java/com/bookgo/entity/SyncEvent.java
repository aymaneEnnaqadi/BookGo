package com.bookgo.entity;

/** What book-service must know about a delivery. */
public enum SyncEvent {

	DELIVERY_CREATED, OUTBOUND_RECEIVED, RETURN_RECEIVED, DELIVERY_CANCELLED

}
