package com.bookgo.entity;

public enum SyncStatus {

	PENDING, PROCESSED,
	/** Refused by book-service for good: it is not sent again. */
	FAILED

}
