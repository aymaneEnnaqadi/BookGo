package com.bookgo.dto;

import java.util.UUID;

/** What user-service says about an account. */
public record InternalUserDto(UUID id, String displayName, boolean active) {
}
