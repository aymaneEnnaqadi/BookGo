package com.bookgo.service.impl;

import com.bookgo.exception.BusinessException;
import org.hibernate.exception.ConstraintViolationException;

import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.http.HttpStatus;

/** Errors shared by the account services. */
final class AccountErrors {

	private AccountErrors() {
	}

	static BusinessException inactive(String message) {
		return new BusinessException(HttpStatus.FORBIDDEN, "ACCOUNT_INACTIVE", message);
	}

	static BusinessException notFound(String message) {
		return new BusinessException(HttpStatus.NOT_FOUND, "NOT_FOUND", message);
	}

	/** Whether the database refused a row because of this constraint. */
	static boolean violates(DataIntegrityViolationException ex, String constraint) {
		return ex.getCause() instanceof ConstraintViolationException violation
				&& constraint.equals(violation.getConstraintName());
	}

}
