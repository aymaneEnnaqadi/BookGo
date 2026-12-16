package com.bookgo.dto;

import java.util.List;

/** One page of a list (docs/API-CONTRACTS.md, section 1). */
public record PageDto<T>(List<T> content, int page, int size, long totalElements) {
}
