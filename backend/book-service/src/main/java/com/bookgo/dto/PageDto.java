package com.bookgo.dto;

import java.util.List;

import org.springframework.data.domain.Page;

/** One page of a list (docs/API-CONTRACTS.md, section 1). */
public record PageDto<T>(List<T> content, int page, int size, long totalElements) {

	public static <T> PageDto<T> of(Page<T> page) {
		return new PageDto<>(page.getContent(), page.getNumber(), page.getSize(), page.getTotalElements());
	}

}
