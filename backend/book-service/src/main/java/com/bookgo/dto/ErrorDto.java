package com.bookgo.dto;

import java.util.List;

/** Error body shared by every service (docs/API-CONTRACTS.md, section 1). */
public record ErrorDto(String code, String message, List<FieldErrorDto> fieldErrors, String traceId) {

	public record FieldErrorDto(String field, String message) {
	}

}
