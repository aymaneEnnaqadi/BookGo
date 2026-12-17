package com.bookgo.service.impl;

import java.time.Instant;
import java.util.UUID;
import java.util.function.Consumer;

import com.bookgo.client.BookClient;
import com.bookgo.dto.SyncRequest;
import com.bookgo.entity.Delivery;
import com.bookgo.entity.PendingSync;
import com.bookgo.entity.SyncEvent;
import com.bookgo.entity.SyncStatus;
import com.bookgo.exception.BusinessException;
import com.bookgo.repository.PendingSyncRepository;
import com.bookgo.service.ISyncService;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import org.springframework.data.domain.Limit;
import org.springframework.http.HttpStatus;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.support.TransactionOperations;

/** An event can be sent twice, for example when its answer is lost: book-service ignores the second one. */
@Service
public class SyncServiceImpl implements ISyncService {

	private static final Logger log = LoggerFactory.getLogger(SyncServiceImpl.class);

	private static final Limit BATCH = Limit.of(50);

	private final PendingSyncRepository events;

	private final BookClient books;

	private final TransactionOperations transaction;

	public SyncServiceImpl(PendingSyncRepository events, BookClient books, TransactionOperations transaction) {
		this.events = events;
		this.books = books;
		this.transaction = transaction;
	}

	@Override
	@Transactional(propagation = Propagation.MANDATORY)
	public void record(Delivery delivery, SyncEvent event) {
		this.events.save(new PendingSync(delivery, event));
	}

	@Override
	public void sendNow(UUID deliveryId) {
		try {
			send(deliveryId);
		}
		catch (RuntimeException ex) { // The change is saved: the user must not see an error.
			log.error("Could not send the events of delivery {}", deliveryId, ex);
		}
	}

	@Override
	@Scheduled(initialDelayString = "${bookgo.sync.interval}", fixedDelayString = "${bookgo.sync.interval}")
	public void sendDue() {
		for (UUID deliveryId : this.events.findDueDeliveries(Instant.now(), BATCH)) {
			if (!send(deliveryId)) {
				return; // book-service is stopped: the others would wait for nothing.
			}
		}
	}

	/** In order, up to the first event that book-service did not answer. Returns false in that case. */
	private boolean send(UUID deliveryId) {
		for (PendingSync event : this.events.findWaiting(deliveryId)) {
			try {
				this.books.sync(event.getPayload().borrowingId(), new SyncRequest(event.getId(), deliveryId,
						event.getPayload().type(), event.getEventType(), event.getPayload().occurredAt()));
				finish(event, PendingSync::succeed);
			}
			catch (BusinessException ex) {
				if (ex.getStatus() == HttpStatus.SERVICE_UNAVAILABLE) {
					finish(event, PendingSync::retryLater);
					return false;
				}
				finish(event, PendingSync::fail);
				log.error("book-service refused {} of delivery {} for good: {} {}", event.getEventType(), deliveryId,
						ex.getCode(), ex.getMessage());
			}
		}
		return true;
	}

	/** Two sendings can overlap: the result of the first one that ends is kept. */
	private void finish(PendingSync event, Consumer<PendingSync> result) {
		this.transaction.executeWithoutResult((status) -> this.events.findForUpdate(event.getId())
			.filter((found) -> found.getStatus() == SyncStatus.PENDING)
			.ifPresent(result));
	}

}
