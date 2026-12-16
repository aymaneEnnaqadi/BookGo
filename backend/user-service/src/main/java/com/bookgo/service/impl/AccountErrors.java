package com.bookgo.service.impl;

import com.bookgo.exception.BusinessException;

import org.springframework.http.HttpStatus;

/** Errors shared by the account services. */
final class AccountErrors {

	private AccountErrors() {
	}

	static BusinessException inactive(String message) {
		return new BusinessException(HttpStatus.FORBIDDEN, "ACCOUNT_INACTIVE", message);
	}

}
