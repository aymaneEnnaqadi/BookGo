package com.bookgo.dto;

import com.bookgo.entity.CodeOperation;

/** For the member who shows the code, and nobody else. */
public record CodeDto(CodeOperation operation, String code) {

	/** Without the code, in case somebody logs it. */
	@Override
	public String toString() {
		return "CodeDto[operation=" + this.operation + "]";
	}

}
