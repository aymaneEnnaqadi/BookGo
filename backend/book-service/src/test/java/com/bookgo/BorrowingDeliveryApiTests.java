package com.bookgo;

import static org.assertj.core.api.Assertions.assertThat;
import static org.hamcrest.Matchers.hasSize;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.Base64;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.concurrent.CyclicBarrier;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.RepeatedTest;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.CsvSource;
import org.junit.jupiter.params.provider.ValueSource;
import tools.jackson.databind.json.JsonMapper;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.context.annotation.Import;
import org.springframework.http.MediaType;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultActions;

/** The internal routes that delivery-service calls, through the real security filters and database. */
@SpringBootTest
@AutoConfigureMockMvc
@Import(TestDatabase.class)
class BorrowingDeliveryApiTests {

	private static final UUID SALMA = UUID.fromString("10000000-0000-4000-8000-000000000001");

	private static final UUID YOUSSEF = UUID.fromString("10000000-0000-4000-8000-000000000002");

	private static final UUID BOOK = UUID.fromString("20000000-0000-4000-8000-000000000001");

	private static final UUID BORROWING = UUID.fromString("30000000-0000-4000-8000-000000000001");

	private static final UUID OUTBOUND = UUID.fromString("40000000-0000-4000-8000-000000000001");

	private static final UUID RETURN = UUID.fromString("40000000-0000-4000-8000-000000000002");

	private static final String SERVICE = "Basic " + Base64.getEncoder()
		.encodeToString("test-services:test-internal-password".getBytes(StandardCharsets.UTF_8));

	@Autowired
	private MockMvc mvc;

	@Autowired
	private JdbcTemplate jdbc;

	@Autowired
	private JsonMapper json;

	/** Youssef borrows a book of Salma, who accepted. */
	@BeforeEach
	void acceptedBorrowing() {
		this.jdbc.update("delete from borrowings");
		this.jdbc.update("delete from books");
		this.jdbc.update("""
				insert into books (id, owner_id, owner_name, title, author, category, description, condition, status)
				values (?, ?, 'Salma Bennani', 'Atomic Habits', 'James Clear', 'SELF_HELP', 'Lu une fois.', 'GOOD',
				'RESERVED')""", BOOK, SALMA);
		this.jdbc.update("""
				insert into borrowings (id, book_id, owner_id, borrower_id, borrower_name, status, owner_pickup_address,
				accepted_at) values (?, ?, ?, ?, 'Youssef Amrani', 'ACCEPTED', '12, rue Ibn Batouta, Fès', now())""",
				BORROWING, BOOK, SALMA, YOUSSEF);
	}

	// Reservation

	@Test
	void reservationGivesWhatTheDeliveryNeeds() throws Exception {
		for (int i = 0; i < 2; i++) { // The same request can be sent again.
			reserve(OUTBOUND, "OUTBOUND", YOUSSEF).andExpect(status().isOk())
				.andExpect(jsonPath("$.length()").value(8))
				.andExpect(jsonPath("$.borrowingId").value(BORROWING.toString()))
				.andExpect(jsonPath("$.status").value("ACCEPTED"))
				.andExpect(jsonPath("$.bookTitle").value("Atomic Habits"))
				.andExpect(jsonPath("$.ownerId").value(SALMA.toString()))
				.andExpect(jsonPath("$.ownerName").value("Salma Bennani"))
				.andExpect(jsonPath("$.ownerAddress").value("12, rue Ibn Batouta, Fès"))
				.andExpect(jsonPath("$.borrowerId").value(YOUSSEF.toString()))
				.andExpect(jsonPath("$.borrowerName").value("Youssef Amrani"));
		}
		assertThat(link("outbound")).isEqualTo(OUTBOUND);
	}

	@Test
	void secondDeliveryIsRefused() throws Exception {
		reserve(OUTBOUND, "OUTBOUND", YOUSSEF).andExpect(status().isOk());

		reserve(UUID.randomUUID(), "OUTBOUND", YOUSSEF).andExpect(status().isConflict())
			.andExpect(jsonPath("$.code").value("DELIVERY_ALREADY_EXISTS"));
		assertThat(link("outbound")).isEqualTo(OUTBOUND);
	}

	@RepeatedTest(5)
	void oneOfTwoSimultaneousReservationsSucceeds() throws Exception {
		CyclicBarrier start = new CyclicBarrier(2);
		List<Integer> results = new ArrayList<>();
		try (ExecutorService threads = Executors.newFixedThreadPool(2)) {
			List<Future<Integer>> calls = new ArrayList<>();
			for (UUID delivery : List.of(OUTBOUND, RETURN)) {
				calls.add(threads.submit(() -> {
					start.await();
					return reserve(delivery, "OUTBOUND", YOUSSEF).andReturn().getResponse().getStatus();
				}));
			}
			for (Future<Integer> call : calls) {
				results.add(call.get());
			}
		}
		assertThat(results).containsExactlyInAnyOrder(200, 409);
	}

	@Test
	void onlyTheBorrowerOrganisesADelivery() throws Exception {
		reserve(OUTBOUND, "OUTBOUND", SALMA).andExpect(status().isForbidden())
			.andExpect(jsonPath("$.code").value("ACCESS_DENIED"));
		reserve(OUTBOUND, "OUTBOUND", UUID.randomUUID()).andExpect(status().isNotFound())
			.andExpect(jsonPath("$.code").value("NOT_FOUND"));
		call(UUID.randomUUID(), "reserve-delivery", reservation(OUTBOUND, "OUTBOUND", YOUSSEF), SERVICE)
			.andExpect(status().isNotFound());
		assertThat(link("outbound")).isNull();
	}

	@ParameterizedTest
	@CsvSource({ "OUTBOUND,PENDING", "OUTBOUND,REJECTED", "OUTBOUND,BORROWED", "OUTBOUND,CANCELLED",
			"OUTBOUND,COMPLETED", "RETURN,ACCEPTED", "RETURN,COMPLETED", "RETURN,PENDING" })
	void deliveryNeedsTheRightMoment(String type, String state) throws Exception {
		this.jdbc.update("update borrowings set status = ?", state);

		reserve(OUTBOUND, type, YOUSSEF).andExpect(status().isConflict())
			.andExpect(jsonPath("$.code").value("INVALID_BORROWING_STATE"));
		assertThat(link("outbound")).isNull();
		assertThat(link("return")).isNull();
	}

	// Events

	@Test
	void wholeLoanFollowsTheEventsAndRepeatedOnesChangeNothing() throws Exception {
		reserve(OUTBOUND, "OUTBOUND", YOUSSEF);
		sync(OUTBOUND, "OUTBOUND", "DELIVERY_CREATED");
		assertState("ACCEPTED", "RESERVED");
		sync(OUTBOUND, "OUTBOUND", "OUTBOUND_RECEIVED");
		assertState("BORROWED", "BORROWED");
		assertThat(this.jdbc.queryForObject("select borrowed_at = '2026-12-17T10:00:00Z' from borrowings",
				Boolean.class))
			.isTrue();

		reserve(RETURN, "RETURN", YOUSSEF).andExpect(status().isOk());
		assertState("BORROWED", "BORROWED");
		sync(RETURN, "RETURN", "DELIVERY_CREATED");
		assertState("RETURNING", "BORROWED");
		// A late copy of an old event.
		sync(OUTBOUND, "OUTBOUND", "OUTBOUND_RECEIVED");
		assertState("RETURNING", "BORROWED");
		sync(RETURN, "RETURN", "RETURN_RECEIVED");
		assertState("COMPLETED", "AVAILABLE");

		// The book is already lent to somebody else.
		this.jdbc.update("update books set status = 'RESERVED'");
		sync(RETURN, "RETURN", "RETURN_RECEIVED");
		sync(RETURN, "RETURN", "DELIVERY_CREATED");
		sync(OUTBOUND, "OUTBOUND", "OUTBOUND_RECEIVED");
		assertState("COMPLETED", "RESERVED");
	}

	@Test
	void cancelledOutboundDeliveryIsReleased() throws Exception {
		reserve(OUTBOUND, "OUTBOUND", YOUSSEF);
		sync(OUTBOUND, "OUTBOUND", "DELIVERY_CANCELLED");
		assertState("ACCEPTED", "RESERVED");
		assertThat(link("outbound")).isNull();

		// A new delivery is not released by a late copy of the old event.
		UUID second = UUID.randomUUID();
		reserve(second, "OUTBOUND", YOUSSEF).andExpect(status().isOk());
		sync(OUTBOUND, "OUTBOUND", "DELIVERY_CANCELLED");
		assertThat(link("outbound")).isEqualTo(second);
	}

	@Test
	void cancelledReturnGoesBackToBorrowed() throws Exception {
		this.jdbc.update("update borrowings set status = 'BORROWED', outbound_delivery_id = ?", OUTBOUND);
		this.jdbc.update("update books set status = 'BORROWED'");
		reserve(RETURN, "RETURN", YOUSSEF).andExpect(status().isOk());
		sync(RETURN, "RETURN", "DELIVERY_CREATED");

		sync(RETURN, "RETURN", "DELIVERY_CANCELLED");
		assertState("BORROWED", "BORROWED");
		assertThat(link("return")).isNull();
		assertThat(link("outbound")).isEqualTo(OUTBOUND);
	}

	@Test
	void impossibleEventsAreRefused() throws Exception {
		reserve(OUTBOUND, "OUTBOUND", YOUSSEF);
		for (ResultActions refused : List.of(send(UUID.randomUUID(), "OUTBOUND", "OUTBOUND_RECEIVED"),
				send(UUID.randomUUID(), "OUTBOUND", "DELIVERY_CREATED"), send(OUTBOUND, "RETURN", "RETURN_RECEIVED"))) {
			refused.andExpect(status().isConflict()).andExpect(jsonPath("$.code").value("INVALID_BORROWING_STATE"));
		}
		assertState("ACCEPTED", "RESERVED");

		sync(OUTBOUND, "OUTBOUND", "OUTBOUND_RECEIVED");
		send(OUTBOUND, "OUTBOUND", "DELIVERY_CANCELLED").andExpect(status().isConflict());
		assertState("BORROWED", "BORROWED");
		assertThat(link("outbound")).isEqualTo(OUTBOUND);
	}

	// Access

	@ParameterizedTest
	@ValueSource(strings = { "reserve-delivery", "sync" })
	void onlyTheServicesHaveAccess(String route) throws Exception {
		String wrong = "Basic "
				+ Base64.getEncoder().encodeToString("test-services:wrong".getBytes(StandardCharsets.UTF_8));
		for (String credentials : List.of(wrong, "Bearer " + TestTokens.create(YOUSSEF, "MEMBER"),
				"Bearer " + TestTokens.create(YOUSSEF, "ADMIN"))) {
			call(BORROWING, route, reservation(OUTBOUND, "OUTBOUND", YOUSSEF), credentials)
				.andExpect(status().isUnauthorized());
		}
		assertThat(link("outbound")).isNull();
	}

	@Test
	void incompleteRequestsAreRefused() throws Exception {
		call(BORROWING, "reserve-delivery", Map.of(), SERVICE).andExpect(status().isBadRequest())
			.andExpect(jsonPath("$.fieldErrors", hasSize(3)));
		call(BORROWING, "sync", Map.of(), SERVICE).andExpect(status().isBadRequest())
			.andExpect(jsonPath("$.fieldErrors", hasSize(5)));
	}

	private ResultActions reserve(UUID delivery, String type, UUID borrower) throws Exception {
		return call(BORROWING, "reserve-delivery", reservation(delivery, type, borrower), SERVICE);
	}

	private static Map<String, String> reservation(UUID delivery, String type, UUID borrower) {
		return Map.of("deliveryId", delivery.toString(), "type", type, "borrowerId", borrower.toString());
	}

	/** Sends the event twice: the second time must change nothing. */
	private void sync(UUID delivery, String type, String event) throws Exception {
		send(delivery, type, event).andExpect(status().isNoContent());
		send(delivery, type, event).andExpect(status().isNoContent());
	}

	private ResultActions send(UUID delivery, String type, String event) throws Exception {
		return call(BORROWING, "sync", Map.of("operationId", UUID.randomUUID().toString(), "deliveryId",
				delivery.toString(), "type", type, "eventType", event, "occurredAt", "2026-12-17T10:00:00Z"), SERVICE);
	}

	private ResultActions call(UUID borrowing, String route, Map<String, String> body, String credentials)
			throws Exception {
		return this.mvc.perform(post("/internal/borrowings/" + borrowing + "/" + route)
			.header("Authorization", credentials)
			.contentType(MediaType.APPLICATION_JSON)
			.content(this.json.writeValueAsString(body)));
	}

	private void assertState(String borrowing, String book) {
		assertThat(this.jdbc.queryForObject("select status from borrowings", String.class)).isEqualTo(borrowing);
		assertThat(this.jdbc.queryForObject("select status from books", String.class)).isEqualTo(book);
	}

	private UUID link(String type) {
		return this.jdbc.queryForObject("select " + type + "_delivery_id from borrowings", UUID.class);
	}

}
