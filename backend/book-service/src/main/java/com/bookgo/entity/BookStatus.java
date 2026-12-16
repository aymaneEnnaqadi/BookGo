package com.bookgo.entity;

public enum BookStatus {

	AVAILABLE, RESERVED, BORROWED,

	/** Withdrawn by its owner, for good. */
	UNAVAILABLE

}
