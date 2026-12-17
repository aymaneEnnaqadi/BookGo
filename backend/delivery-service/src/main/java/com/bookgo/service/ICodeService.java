package com.bookgo.service;

import java.util.Optional;
import java.util.UUID;

import com.bookgo.dto.CodeDto;
import com.bookgo.entity.CodeOperation;
import com.bookgo.entity.Delivery;
import com.bookgo.exception.BusinessException;

/** The codes that prove the two handovers of a delivery. */
public interface ICodeService {

	/** Creates both codes. Must run in the transaction of the assignment. */
	void createCodes(Delivery delivery);

	/** Only the member who shows this code can read it. */
	CodeDto getCode(UUID userId, UUID deliveryId, CodeOperation operation);

	/**
	 * Uses the code, or gives the refusal. The refusal is returned and not thrown: an exception would cancel the
	 * transaction, and the failed attempt with it. Must run in the transaction that holds the lock of the delivery.
	 */
	Optional<BusinessException> verify(Delivery delivery, CodeOperation operation, String code);

}
