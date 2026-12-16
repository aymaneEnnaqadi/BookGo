package com.bookgo.service;

import java.util.UUID;

import com.bookgo.dto.BookDto;
import com.bookgo.dto.BookRequest;
import com.bookgo.dto.PageDto;
import com.bookgo.entity.BookCategory;

import org.springframework.core.io.Resource;

/** In every method, userId is the authenticated member. */
public interface IBookService {

	/** Available books only. The text is searched in the title and the author; it can be null, like the category. */
	PageDto<BookDto> searchCatalogue(String text, BookCategory category, int page, int size);

	/** All the books of the member, whatever their status. */
	PageDto<BookDto> searchOwnBooks(UUID userId, String text, BookCategory category, int page, int size);

	BookDto getBook(UUID userId, UUID bookId);

	BookDto publish(UUID userId, BookRequest request);

	BookDto update(UUID userId, UUID bookId, BookRequest request);

	void withdraw(UUID userId, UUID bookId);

	/** Replaces the cover. The file is null when none was sent. */
	BookDto changeCover(UUID userId, UUID bookId, byte[] file);

	/** The cover, always in JPEG. */
	Resource getCover(UUID userId, UUID bookId);

}
