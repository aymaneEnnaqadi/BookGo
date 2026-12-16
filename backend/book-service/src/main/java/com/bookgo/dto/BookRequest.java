package com.bookgo.dto;

import com.bookgo.entity.BookCategory;
import com.bookgo.entity.BookCondition;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

/** What the owner writes about a book, to publish it or to change it. */
public record BookRequest(
		@NotBlank(message = "Le titre est obligatoire.") @Size(max = 200,
				message = "Le titre ne doit pas dépasser 200 caractères.") String title,
		@NotBlank(message = "L'auteur est obligatoire.") @Size(max = 150,
				message = "L'auteur ne doit pas dépasser 150 caractères.") String author,
		@NotNull(message = "Choisissez une catégorie.") BookCategory category,
		@NotBlank(message = "La description est obligatoire.") @Size(max = 1000,
				message = "La description ne doit pas dépasser 1 000 caractères.") String description,
		@NotNull(message = "Choisissez l'état du livre.") BookCondition condition) {

	public BookRequest {
		title = strip(title);
		author = strip(author);
		description = strip(description);
	}

	private static String strip(String value) {
		return (value == null) ? null : value.strip();
	}

}
