package com.bookgo.dto;

import java.util.List;
import java.util.UUID;

import com.bookgo.entity.Role;

/** What the other services may know about an account: no email and no phone. */
public record InternalUserDto(UUID id, String displayName, boolean active, List<Role> roles) {
}
