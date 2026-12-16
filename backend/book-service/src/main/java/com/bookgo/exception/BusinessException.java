package com.bookgo.exception;

import org.springframework.http.HttpStatus;

/** A refused operation, with an error code from docs/API-CONTRACTS.md and a French message for the user. */
public class BusinessException extends RuntimeException {

	private final HttpStatus status;

	private final String code;

	public BusinessException(HttpStatus status, String code, String message) {
		super(message);
		this.status = status;
		this.code = code;
	}

	public HttpStatus getStatus() {
		return this.status;
	}

	public String getCode() {
		return this.code;
	}

}
