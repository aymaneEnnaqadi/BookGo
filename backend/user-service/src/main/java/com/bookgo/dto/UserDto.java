package com.bookgo.dto;

import java.util.List;
import java.util.UUID;

import com.bookgo.entity.Role;
import com.bookgo.entity.UserStatus;

/** An account, for its owner and the administrators only. */
public record UserDto(UUID id, String fullName, String email, String phone, List<Role> roles, UserStatus status) {
}
