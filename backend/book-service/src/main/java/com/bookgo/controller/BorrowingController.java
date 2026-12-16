package com.bookgo.controller;

import java.util.Locale;
import java.util.Set;
import java.util.UUID;

import com.bookgo.dto.AcceptBorrowingRequest;
import com.bookgo.dto.BorrowingDto;
import com.bookgo.dto.BorrowingRequest;
import com.bookgo.dto.PageDto;
import com.bookgo.entity.BorrowingScope;
import com.bookgo.entity.BorrowingStatus;
import com.bookgo.service.IBorrowingService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.Pattern;

import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/borrowings")
public class BorrowingController {

	private final IBorrowingService borrowingService;

	public BorrowingController(IBorrowingService borrowingService) {
		this.borrowingService = borrowingService;
	}

	@GetMapping
	PageDto<BorrowingDto> search(@AuthenticationPrincipal Jwt token,
			@RequestParam(defaultValue = "all") @Pattern(regexp = "all|incoming|outgoing") String scope,
			@RequestParam(required = false) Set<BorrowingStatus> status, @RequestParam(required = false) UUID bookId,
			@RequestParam(defaultValue = "0") @Min(0) int page,
			@RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
		return this.borrowingService.search(userId(token), BorrowingScope.valueOf(scope.toUpperCase(Locale.ROOT)),
				status, bookId, page, size);
	}

	@GetMapping("/{id}")
	BorrowingDto getBorrowing(@AuthenticationPrincipal Jwt token, @PathVariable UUID id) {
		return this.borrowingService.getBorrowing(userId(token), id);
	}

	@PostMapping
	@ResponseStatus(HttpStatus.CREATED)
	BorrowingDto request(@AuthenticationPrincipal Jwt token, @Valid @RequestBody BorrowingRequest request) {
		return this.borrowingService.request(userId(token), request.bookId());
	}

	@PatchMapping("/{id}/accept")
	BorrowingDto accept(@AuthenticationPrincipal Jwt token, @PathVariable UUID id,
			@Valid @RequestBody AcceptBorrowingRequest request) {
		return this.borrowingService.accept(userId(token), id, request.ownerPickupAddress());
	}

	@PatchMapping("/{id}/reject")
	BorrowingDto reject(@AuthenticationPrincipal Jwt token, @PathVariable UUID id) {
		return this.borrowingService.reject(userId(token), id);
	}

	@PatchMapping("/{id}/cancel")
	BorrowingDto cancel(@AuthenticationPrincipal Jwt token, @PathVariable UUID id) {
		return this.borrowingService.cancel(userId(token), id);
	}

	private static UUID userId(Jwt token) {
		return UUID.fromString(token.getSubject());
	}

}
