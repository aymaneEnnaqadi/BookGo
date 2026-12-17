package com.bookgo.client;

import java.util.UUID;

import com.bookgo.dto.ReserveDeliveryRequest;
import com.bookgo.dto.ReservedDeliveryDto;
import com.bookgo.dto.SyncRequest;

import org.springframework.stereotype.Component;
import org.springframework.web.client.RestClient;

/** Calls the internal API of book-service. Every call can be repeated safely. */
@Component
public class BookClient {

	private static final String SERVICE = "book-service";

	private final RestClient http;

	BookClient(InternalApi api) {
		this.http = api.clientOf(SERVICE);
	}

	/** Keeps the place of a delivery in its borrowing, before the delivery exists. */
	public ReservedDeliveryDto reserveDelivery(UUID borrowingId, ReserveDeliveryRequest request) {
		return InternalApi.call(SERVICE,
				() -> this.http.post()
					.uri("/internal/borrowings/{id}/reserve-delivery", borrowingId)
					.body(request)
					.retrieve()
					.body(ReservedDeliveryDto.class));
	}

	public void sync(UUID borrowingId, SyncRequest request) {
		InternalApi.call(SERVICE,
				() -> this.http.post()
					.uri("/internal/borrowings/{id}/sync", borrowingId)
					.body(request)
					.retrieve()
					.toBodilessEntity());
	}

}
