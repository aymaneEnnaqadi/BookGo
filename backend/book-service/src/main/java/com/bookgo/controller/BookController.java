package com.bookgo.controller;

import java.io.IOException;
import java.time.Duration;
import java.util.UUID;

import com.bookgo.dto.BookDto;
import com.bookgo.dto.BookRequest;
import com.bookgo.dto.PageDto;
import com.bookgo.entity.BookCategory;
import com.bookgo.service.IBookService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.Pattern;

import org.springframework.core.io.Resource;
import org.springframework.http.CacheControl;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;

@RestController
@RequestMapping("/api/v1/books")
public class BookController {

	private final IBookService bookService;

	public BookController(IBookService bookService) {
		this.bookService = bookService;
	}

	@GetMapping
	PageDto<BookDto> search(@AuthenticationPrincipal Jwt token, @RequestParam(required = false) String q,
			@RequestParam(required = false) BookCategory category,
			@RequestParam(required = false) @Pattern(regexp = "me") String owner,
			@RequestParam(defaultValue = "0") @Min(0) int page,
			@RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
		return (owner == null) ? this.bookService.searchCatalogue(q, category, page, size)
				: this.bookService.searchOwnBooks(userId(token), q, category, page, size);
	}

	@GetMapping("/{id}")
	BookDto getBook(@AuthenticationPrincipal Jwt token, @PathVariable UUID id) {
		return this.bookService.getBook(userId(token), id);
	}

	@PostMapping
	@ResponseStatus(HttpStatus.CREATED)
	BookDto publish(@AuthenticationPrincipal Jwt token, @Valid @RequestBody BookRequest request) {
		return this.bookService.publish(userId(token), request);
	}

	@PutMapping("/{id}")
	BookDto update(@AuthenticationPrincipal Jwt token, @PathVariable UUID id,
			@Valid @RequestBody BookRequest request) {
		return this.bookService.update(userId(token), id, request);
	}

	@DeleteMapping("/{id}")
	@ResponseStatus(HttpStatus.NO_CONTENT)
	void withdraw(@AuthenticationPrincipal Jwt token, @PathVariable UUID id) {
		this.bookService.withdraw(userId(token), id);
	}

	@PutMapping(path = "/{id}/cover", consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
	BookDto changeCover(@AuthenticationPrincipal Jwt token, @PathVariable UUID id,
			@RequestParam(required = false) MultipartFile file) throws IOException {
		return this.bookService.changeCover(userId(token), id, (file == null) ? null : file.getBytes());
	}

	/** Kept by the applications, because the address changes with the photo. Never by a shared cache. */
	@GetMapping(path = "/{id}/cover", produces = MediaType.IMAGE_JPEG_VALUE)
	ResponseEntity<Resource> getCover(@AuthenticationPrincipal Jwt token, @PathVariable UUID id) {
		return ResponseEntity.ok()
			.contentType(MediaType.IMAGE_JPEG)
			.cacheControl(CacheControl.maxAge(Duration.ofDays(365)).cachePrivate().immutable())
			.body(this.bookService.getCover(userId(token), id));
	}

	private static UUID userId(Jwt token) {
		return UUID.fromString(token.getSubject());
	}

}
