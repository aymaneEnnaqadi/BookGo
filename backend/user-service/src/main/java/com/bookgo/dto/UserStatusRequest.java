package com.bookgo.dto;

import com.bookgo.entity.UserStatus;
import jakarta.validation.constraints.NotNull;

/** The new state of an account, chosen by an administrator. */
public record UserStatusRequest(@NotNull(message = "Le statut est obligatoire.") UserStatus status) {
}
