package com.bookgo.service;

import java.util.UUID;

import com.bookgo.dto.DeliveryDto;

/**
 * The steps of a delivery after its assignment, for its own driver only. A driver who became unavailable or suspended
 * can still finish: they may hold the book.
 */
public interface ITransportService {

	/** The code comes from the sender. A wrong one uses an attempt and leaves the status. */
	DeliveryDto verifyPickup(UUID userId, UUID deliveryId, String code);

	DeliveryDto start(UUID userId, UUID deliveryId);

	/** The code comes from the recipient. The borrowing changes now, before the payment. */
	DeliveryDto verifyDelivery(UUID userId, UUID deliveryId, String code);

	/** Records the confirmed price, once, and ends the delivery. */
	DeliveryDto pay(UUID userId, UUID deliveryId);

	/** The book stays unavailable, and no other delivery replaces this one. */
	DeliveryDto fail(UUID userId, UUID deliveryId, String reason);

}
