package com.bookgo.entity;

public enum BorrowingStatus {

	/** Waits for the answer of the owner. */
	PENDING,

	/** The book is reserved for the borrower. */
	ACCEPTED, REJECTED,

	/** The borrower has received the book. */
	BORROWED, RETURNING,

	/** The owner has the book again. */
	COMPLETED, CANCELLED

}
