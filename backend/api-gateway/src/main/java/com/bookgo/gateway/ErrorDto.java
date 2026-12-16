package com.bookgo.gateway;

import java.util.List;

/** Error body shared by every service (docs/API-CONTRACTS.md, section 1). The gateway never names a field. */
public record ErrorDto(String code, String message, List<Object> fieldErrors, String traceId) {
}
