package com.bookgo.mapper;

import com.bookgo.dto.BookDto;
import com.bookgo.dto.PageDto;
import com.bookgo.entity.Book;

import org.springframework.data.domain.Page;
import org.springframework.stereotype.Component;

@Component
public class BookMapper {

	public BookDto toDto(Book book) {
		return new BookDto(book.getId(), book.getOwnerId(), book.getOwnerName(), book.getTitle(), book.getAuthor(),
				book.getCategory(), book.getDescription(), book.getCondition(), coverUrl(book), book.getStatus());
	}

	public PageDto<BookDto> toDto(Page<Book> page) {
		return PageDto.of(page.map(this::toDto));
	}

	/** The address changes with the photo, so the applications can keep the photo in their cache. */
	static String coverUrl(Book book) {
		String path = book.getCoverPath();
		return (path == null) ? null
				: "/books/" + book.getId() + "/cover?v=" + path.substring(0, path.lastIndexOf('.'));
	}

}
