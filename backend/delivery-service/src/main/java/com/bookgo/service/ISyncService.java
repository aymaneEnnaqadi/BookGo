package com.bookgo.service;

import java.util.UUID;

import com.bookgo.entity.Delivery;
import com.bookgo.entity.SyncEvent;

/** Tells book-service what happened to a delivery, even when book-service is stopped at that moment. */
public interface ISyncService {

	/** Must run in the transaction of the change itself, so that neither is kept without the other. */
	void record(Delivery delivery, SyncEvent event);

	/** To call after that transaction. A failure is not an error for the user: {@link #sendDue()} tries again. */
	void sendNow(UUID deliveryId);

	/** Sends what could not be sent before. */
	void sendDue();

}
