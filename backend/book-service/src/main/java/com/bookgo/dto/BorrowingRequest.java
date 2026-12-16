package com.bookgo.dto;

import java.util.UUID;

import jakarta.validation.constraints.NotNull;

public record BorrowingRequest(@NotNull(message = "Choisissez un livre.") UUID bookId) {
}
