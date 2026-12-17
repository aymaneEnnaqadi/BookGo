package com.bookgo.service;

import java.util.UUID;

import com.bookgo.dto.ReserveDeliveryRequest;
import com.bookgo.dto.ReservedDeliveryDto;
import com.bookgo.dto.SyncRequest;

/** Links between the borrowings and the deliveries of delivery-service. Every call can be repeated safely. */
public interface IBorrowingDeliveryService {

	/** Links the future delivery to the borrowing, so that no other one can be created meanwhile. */
	ReservedDeliveryDto reserve(UUID borrowingId, ReserveDeliveryRequest request);

	/** Changes the borrowing and its book after an event of its delivery. */
	void apply(UUID borrowingId, SyncRequest request);

}
