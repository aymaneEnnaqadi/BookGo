package com.bookgo.dto;

import java.util.UUID;

import com.bookgo.entity.BookCategory;
import com.bookgo.entity.BookCondition;
import com.bookgo.entity.BookStatus;

/** A book as every member sees it. The coverUrl is relative to /api/v1, and null without a cover. */
public record BookDto(UUID id, UUID ownerId, String ownerName, String title, String author, BookCategory category,
		String description, BookCondition condition, String coverUrl, BookStatus status) {
}
