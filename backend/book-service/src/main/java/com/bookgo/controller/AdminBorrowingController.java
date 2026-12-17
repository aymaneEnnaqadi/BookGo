package com.bookgo.controller;

import java.util.Set;
import java.util.UUID;

import com.bookgo.dto.BorrowingDto;
import com.bookgo.dto.PageDto;
import com.bookgo.entity.BorrowingStatus;
import com.bookgo.service.IBorrowingService;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;

import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

/** The supervision of the borrowings (A03). The owner's pickup address is never in a BorrowingDto. */
@RestController
@RequestMapping("/api/v1/admin/borrowings")
public class AdminBorrowingController {

	private final IBorrowingService borrowingService;

	public AdminBorrowingController(IBorrowingService borrowingService) {
		this.borrowingService = borrowingService;
	}

	@GetMapping
	PageDto<BorrowingDto> search(@AuthenticationPrincipal Jwt token,
			@RequestParam(required = false) Set<BorrowingStatus> status,
			@RequestParam(defaultValue = "0") @Min(0) int page,
			@RequestParam(defaultValue = "20") @Min(1) @Max(100) int size) {
		return this.borrowingService.searchAll(UUID.fromString(token.getSubject()), status, page, size);
	}

}
