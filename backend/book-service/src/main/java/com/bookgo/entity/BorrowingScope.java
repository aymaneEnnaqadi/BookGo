package com.bookgo.entity;

/** Which borrowings of a member are listed. */
public enum BorrowingScope {

	ALL,

	/** Requests for the books of the member. */
	INCOMING,

	/** Requests of the member for the books of others. */
	OUTGOING

}
