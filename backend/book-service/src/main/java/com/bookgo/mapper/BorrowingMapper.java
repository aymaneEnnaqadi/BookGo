package com.bookgo.mapper;

import com.bookgo.dto.BorrowingDto;
import com.bookgo.dto.ReservedDeliveryDto;
import com.bookgo.entity.Book;
import com.bookgo.entity.Borrowing;

import org.springframework.stereotype.Component;

@Component
public class BorrowingMapper {

	public BorrowingDto toDto(Borrowing borrowing) {
		Book book = borrowing.getBook();
		return new BorrowingDto(borrowing.getId(), book.getId(), book.getTitle(), book.getAuthor(),
				BookMapper.coverUrl(book), book.getStatus(), borrowing.getOwnerId(), book.getOwnerName(),
				borrowing.getBorrowerId(), borrowing.getBorrowerName(), borrowing.getStatus(),
				borrowing.getCreatedAt(), borrowing.getAcceptedAt(), borrowing.getBorrowedAt(),
				borrowing.getReturnedAt(), borrowing.getOutboundDeliveryId(), borrowing.getReturnDeliveryId());
	}

	public ReservedDeliveryDto toReservedDeliveryDto(Borrowing borrowing) {
		Book book = borrowing.getBook();
		return new ReservedDeliveryDto(borrowing.getId(), borrowing.getStatus(), book.getTitle(),
				borrowing.getOwnerId(), book.getOwnerName(), borrowing.getOwnerPickupAddress(),
				borrowing.getBorrowerId(), borrowing.getBorrowerName());
	}

}
