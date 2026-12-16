package com.bookgo.exception;

import org.springframework.http.HttpStatus;

public class InvalidCoverException extends BusinessException {

	public InvalidCoverException() {
		super(HttpStatus.BAD_REQUEST, "INVALID_COVER",
				"Cette photo ne peut pas être utilisée. Choisissez une image JPEG ou PNG de 5 Mo maximum.");
	}

}
