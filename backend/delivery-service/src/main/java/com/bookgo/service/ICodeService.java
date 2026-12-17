package com.bookgo.service;

import java.util.UUID;

import com.bookgo.dto.CodeDto;
import com.bookgo.entity.CodeOperation;
import com.bookgo.entity.Delivery;

/** The codes that prove the two handovers of a delivery. */
public interface ICodeService {

	/** Creates both codes. Must run in the transaction of the assignment. */
	void createCodes(Delivery delivery);

	/** Only the member who shows this code can read it. */
	CodeDto getCode(UUID userId, UUID deliveryId, CodeOperation operation);

}
