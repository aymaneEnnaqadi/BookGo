package com.bookgo;

import static org.assertj.core.api.Assertions.assertThat;
import static org.hamcrest.Matchers.containsString;
import static org.hamcrest.Matchers.hasItem;
import static org.hamcrest.Matchers.hasSize;
import static org.hamcrest.Matchers.matchesPattern;
import static org.hamcrest.Matchers.not;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.concurrent.Callable;
import java.util.concurrent.CyclicBarrier;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;

import com.bookgo.service.ISyncService;
import org.junit.jupiter.api.AfterAll;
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
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultActions;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;

/** The price, and a delivery until its assignment or its cancellation, through the real security filters and database. The other services are simulated. */
@SpringBootTest
@AutoConfigureMockMvc
@Import(TestDatabase.class)
class DeliveryApiTests {

	private static final UUID SALMA = UUID.fromString("10000000-0000-4000-8000-000000000001");

	private static final UUID YOUSSEF = UUID.fromString("10000000-0000-4000-8000-000000000002");

	private static final UUID OTHER = UUID.fromString("10000000-0000-4000-8000-000000000003");

	private static final UUID KARIM = UUID.fromString("10000000-0000-4000-8000-000000000004");

	private static final UUID NADIA = UUID.fromString("10000000-0000-4000-8000-000000000005");

	private static final UUID ADMIN = UUID.fromString("10000000-0000-4000-8000-000000000006");

	private static final UUID KARIM_DRIVER = UUID.fromString("50000000-0000-4000-8000-000000000004");

	private static final UUID NADIA_DRIVER = UUID.fromString("50000000-0000-4000-8000-000000000005");

	private static final UUID BORROWING = UUID.fromString("30000000-0000-4000-8000-000000000001");

	private static final UUID DELIVERY = UUID.fromString("40000000-0000-4000-8000-000000000001");

	private static final FakeServices SERVICES = new FakeServices();

	@Autowired
	private MockMvc mvc;

	@Autowired
	private JdbcTemplate jdbc;

	@Autowired
	private JsonMapper json;

	@Autowired
	private ISyncService sync;

	@DynamicPropertySource
	static void services(DynamicPropertyRegistry properties) {
		properties.add("spring.cloud.discovery.client.simple.instances.user-service[0].uri", SERVICES::url);
		properties.add("spring.cloud.discovery.client.simple.instances.book-service[0].uri", SERVICES::url);
	}

	@AfterAll
	static void stopServices() {
		SERVICES.stop();
	}

	/** Youssef borrows a book of Salma. Karim and Nadia are drivers. */
	@BeforeEach
	void start() {
		for (String table : List.of("incidents", "pending_sync", "payments", "verification_codes", "deliveries")) {
			this.jdbc.update("delete from " + table);
		}
		this.jdbc.update("update pricing_config set minimum_price = 10, updated_by = null");
		SERVICES.reset();
		SERVICES.addAccount(SALMA, "Salma Bennani", true);
		SERVICES.addAccount(YOUSSEF, "Youssef Amrani", true);
		SERVICES.addAccount(OTHER, "Autre Membre", true);
		SERVICES.addAccount(KARIM, "Karim Alaoui", true);
		SERVICES.addAccount(NADIA, "Nadia Tazi", true);
		SERVICES.addAccount(ADMIN, "Admin", true);
		SERVICES.addDriver(KARIM_DRIVER, KARIM, true, true, true);
		SERVICES.addDriver(NADIA_DRIVER, NADIA, true, true, true);
		SERVICES.addBorrowing(BORROWING, SALMA, YOUSSEF);
	}

	// Price

	@Test
	void minimumPriceStartsAtTenDirhams() throws Exception {
		call(get("/api/v1/pricing"), YOUSSEF, "MEMBER").andExpect(status().isOk())
			.andExpect(jsonPath("$.minimumPrice").value("10.00"))
			.andExpect(jsonPath("$.currency").value("MAD"))
			.andExpect(jsonPath("$.updatedAt").isNotEmpty());
	}

	@Test
	void onlyAnAdministratorChangesTheMinimumPrice() throws Exception {
		changePrice("12.5", YOUSSEF, "MEMBER").andExpect(status().isForbidden());
		changePrice("12.5", ADMIN, "ADMIN").andExpect(status().isOk())
			.andExpect(jsonPath("$.minimumPrice").value("12.50"));
		call(get("/api/v1/pricing"), ADMIN, "ADMIN").andExpect(jsonPath("$.minimumPrice").value("12.50"));
		assertThat(this.jdbc.queryForObject("select updated_by from pricing_config", UUID.class)).isEqualTo(ADMIN);
	}

	@ParameterizedTest
	@ValueSource(strings = { "-1", "10.123", "123456789" })
	void invalidMinimumPriceIsRefused(String price) throws Exception {
		changePrice(price, ADMIN, "ADMIN").andExpect(status().isBadRequest())
			.andExpect(jsonPath("$.fieldErrors[0].field").value("minimumPrice"));
	}

	// Creation

	@Test
	void outboundGoesFromTheOwnerToTheBorrower() throws Exception {
		create().andExpect(status().isCreated())
			.andExpect(jsonPath("$.id").value(DELIVERY.toString()))
			.andExpect(jsonPath("$.borrowingId").value(BORROWING.toString()))
			.andExpect(jsonPath("$.type").value("OUTBOUND"))
			.andExpect(jsonPath("$.bookTitle").value("Atomic Habits"))
			.andExpect(jsonPath("$.senderId").value(SALMA.toString()))
			.andExpect(jsonPath("$.senderName").value("Salma Bennani"))
			.andExpect(jsonPath("$.recipientId").value(YOUSSEF.toString()))
			.andExpect(jsonPath("$.recipientName").value("Youssef Amrani"))
			.andExpect(jsonPath("$.payerId").value(YOUSSEF.toString()))
			.andExpect(jsonPath("$.driverId").isEmpty())
			.andExpect(jsonPath("$.pickupAddress").value("12, rue Ibn Batouta, Fès"))
			.andExpect(jsonPath("$.destinationAddress").value("El Menzah, Rabat"))
			.andExpect(jsonPath("$.minimumPrice").value("10.00"))
			.andExpect(jsonPath("$.proposedPrice").value("15.00"))
			.andExpect(jsonPath("$.currency").value("MAD"))
			.andExpect(jsonPath("$.status").value("PENDING"))
			.andExpect(jsonPath("$.paymentStatus").value("PENDING"))
			.andExpect(jsonPath("$.createdAt").isNotEmpty());

		assertThat(this.jdbc.queryForObject("select amount::text from payments where status = 'PENDING'",
				String.class)).isEqualTo("15.00");
		assertThat(SERVICES.reservations).singleElement()
			.asString()
			.contains(DELIVERY.toString(), "\"OUTBOUND\"", YOUSSEF.toString());
		assertThat(SERVICES.syncs).singleElement()
			.asString()
			.contains(DELIVERY.toString(), "\"DELIVERY_CREATED\"", "\"OUTBOUND\"", "operationId", "occurredAt");
		assertThat(syncStatus()).isEqualTo("PROCESSED");
	}

	@Test
	void returnGoesBackAndTheBorrowerStillPays() throws Exception {
		create(YOUSSEF, DELIVERY, Map.of("type", "RETURN")).andExpect(status().isCreated())
			.andExpect(jsonPath("$.senderId").value(YOUSSEF.toString()))
			.andExpect(jsonPath("$.recipientId").value(SALMA.toString()))
			.andExpect(jsonPath("$.payerId").value(YOUSSEF.toString()))
			.andExpect(jsonPath("$.pickupAddress").value("El Menzah, Rabat"))
			.andExpect(jsonPath("$.destinationAddress").value("12, rue Ibn Batouta, Fès"));
	}

	@Test
	void priceBelowTheMinimumIsRefused() throws Exception {
		create(YOUSSEF, DELIVERY, Map.of("proposedPrice", "9.99")).andExpect(status().isBadRequest())
			.andExpect(jsonPath("$.code").value("PRICE_BELOW_MINIMUM"))
			.andExpect(jsonPath("$.message").value("Le prix doit être d'au moins 10,00 MAD."));
		assertThat(SERVICES.reservations).isEmpty();
		assertThat(count("deliveries")).isZero();

		create(YOUSSEF, DELIVERY, Map.of("proposedPrice", "10")).andExpect(status().isCreated())
			.andExpect(jsonPath("$.proposedPrice").value("10.00"));
	}

	@Test
	void laterPriceChangeDoesNotTouchADelivery() throws Exception {
		create().andExpect(status().isCreated());
		changePrice("20", ADMIN, "ADMIN").andExpect(status().isOk());

		call(get(path("")), YOUSSEF, "MEMBER").andExpect(jsonPath("$.minimumPrice").value("10.00"))
			.andExpect(jsonPath("$.proposedPrice").value("15.00"));
		// Repeating the first request is still not a new confirmation.
		create().andExpect(status().isCreated());
		create(YOUSSEF, UUID.randomUUID(), Map.of()).andExpect(jsonPath("$.code").value("PRICE_BELOW_MINIMUM"));
	}

	@ParameterizedTest
	@CsvSource({ "borrowingId,", "type,", "borrowerAddress,' '", "proposedPrice,", "proposedPrice,15.001" })
	void invalidRequestIsRefused(String field, String value) throws Exception {
		Map<String, Object> change = new HashMap<>();
		change.put(field, value);
		create(YOUSSEF, DELIVERY, change).andExpect(status().isBadRequest())
			.andExpect(jsonPath("$.code").value("VALIDATION_ERROR"))
			.andExpect(jsonPath("$.fieldErrors[0].field").value(field));
		assertThat(SERVICES.reservations).isEmpty();
	}

	@Test
	void keyIsRequired() throws Exception {
		MockHttpServletRequestBuilder request = post("/api/v1/deliveries").contentType(MediaType.APPLICATION_JSON)
			.content(this.json.writeValueAsString(body(Map.of())));
		call(request, YOUSSEF, "MEMBER").andExpect(status().isBadRequest())
			.andExpect(jsonPath("$.code").value("INVALID_REQUEST"));
		call(request.header("Idempotency-Key", "abc"), YOUSSEF, "MEMBER").andExpect(status().isBadRequest())
			.andExpect(jsonPath("$.code").value("INVALID_REQUEST"));
	}

	@Test
	void sameRequestGivesTheSameDelivery() throws Exception {
		create().andExpect(status().isCreated());
		create().andExpect(status().isCreated()).andExpect(jsonPath("$.id").value(DELIVERY.toString()));

		assertThat(count("deliveries")).isEqualTo(1);
		assertThat(count("payments")).isEqualTo(1);
		assertThat(SERVICES.syncs).hasSize(1);
	}

	@Test
	void keyOfAnotherRequestIsRefused() throws Exception {
		create().andExpect(status().isCreated());
		for (Map<String, Object> change : List.<Map<String, Object>>of(Map.of("proposedPrice", "16.00"),
				Map.of("borrowerAddress", "Ailleurs"), Map.of("type", "RETURN"),
				Map.of("borrowingId", UUID.randomUUID()))) {
			create(YOUSSEF, DELIVERY, change).andExpect(status().isConflict())
				.andExpect(jsonPath("$.code").value("DELIVERY_ALREADY_EXISTS"));
		}
		create(OTHER, DELIVERY, Map.of()).andExpect(status().isConflict());
		assertThat(count("deliveries")).isEqualTo(1);
	}

	@RepeatedTest(5)
	void sameRequestTwiceAtTheSameTimeGivesOneDelivery() throws Exception {
		Callable<Integer> request = () -> create().andReturn().getResponse().getStatus();

		assertThat(together(request, request)).containsExactly(201, 201);
		assertThat(count("deliveries")).isEqualTo(1);
		assertThat(count("payments")).isEqualTo(1);
		assertThat(count("pending_sync")).isEqualTo(1);
	}

	@Test
	void secondDeliveryOfTheSameWayIsRefusedByTheDatabase() throws Exception {
		create().andExpect(status().isCreated());
		create(YOUSSEF, UUID.randomUUID(), Map.of()).andExpect(status().isConflict())
			.andExpect(jsonPath("$.code").value("DELIVERY_ALREADY_EXISTS"));
		this.jdbc.update("update deliveries set status = 'CANCELLED'");
		create(YOUSSEF, UUID.randomUUID(), Map.of()).andExpect(status().isCreated());
	}

	@ParameterizedTest
	@CsvSource({ "409,INVALID_BORROWING_STATE", "409,DELIVERY_ALREADY_EXISTS", "403,ACCESS_DENIED" })
	void refusalOfBookServiceReachesTheUser(int status, String code) throws Exception {
		SERVICES.answerReservationsWith(status, code);

		create().andExpect(status().is(status)).andExpect(jsonPath("$.code").value(code));
		assertThat(count("deliveries")).isZero();
	}

	@Test
	void unknownBorrowingIsNotFound() throws Exception {
		create(YOUSSEF, DELIVERY, Map.of("borrowingId", UUID.randomUUID())).andExpect(status().isNotFound())
			.andExpect(jsonPath("$.code").value("NOT_FOUND"));
	}

	@Test
	void suspendedMemberCannotOrganiseADelivery() throws Exception {
		SERVICES.addAccount(YOUSSEF, "Youssef Amrani", false);
		create().andExpect(status().isForbidden()).andExpect(jsonPath("$.code").value("ACCOUNT_INACTIVE"));
		assertThat(SERVICES.reservations).isEmpty();
	}

	// Synchronisation

	@Test
	void sameRequestContinuesAfterAFailureOfBookService() throws Exception {
		SERVICES.answerReservationsWith(500, "INTERNAL_ERROR");
		create().andExpect(status().isServiceUnavailable())
			.andExpect(jsonPath("$.code").value("SERVICE_UNAVAILABLE"));
		assertThat(count("deliveries")).isZero();

		SERVICES.answerReservationsWith(200, "");
		create().andExpect(status().isCreated());
		assertThat(count("deliveries")).isEqualTo(1);
	}

	@Test
	void eventWaitsUntilBookServiceAnswers() throws Exception {
		SERVICES.answerSyncsWith(500);
		create().andExpect(status().isCreated());
		assertThat(syncStatus()).isEqualTo("PENDING");
		assertThat(SERVICES.syncs).hasSize(1);

		SERVICES.answerSyncsWith(204);
		this.sync.sendDue(); // Too early: the next try is in 10 seconds.
		assertThat(SERVICES.syncs).hasSize(1);

		this.jdbc.update("update pending_sync set next_retry_at = now() - interval '1 second'");
		this.sync.sendDue();
		this.sync.sendDue();
		assertThat(SERVICES.syncs).hasSize(2);
		assertThat(operation(1)).isEqualTo(operation(0));
		assertThat(this.jdbc.queryForMap("select status, attempts, next_retry_at from pending_sync"))
			.containsEntry("status", "PROCESSED")
			.containsEntry("attempts", 2)
			.containsEntry("next_retry_at", null);
	}

	@Test
	void definitiveRefusalIsNotSentAgain() throws Exception {
		SERVICES.answerSyncsWith(409);
		create().andExpect(status().isCreated());
		assertThat(syncStatus()).isEqualTo("FAILED");

		this.sync.sendDue();
		assertThat(SERVICES.syncs).hasSize(1);
	}

	// Acceptance

	@Test
	void driverAcceptsWithTheirProfileAndGetsTheAddresses() throws Exception {
		create().andExpect(status().isCreated());
		accept(KARIM).andExpect(status().isOk())
			.andExpect(jsonPath("$.status").value("ASSIGNED"))
			.andExpect(jsonPath("$.driverId").value(KARIM_DRIVER.toString()))
			.andExpect(jsonPath("$.driverName").value("Karim Alaoui"))
			.andExpect(jsonPath("$.pickupAddress").value("12, rue Ibn Batouta, Fès"))
			.andExpect(jsonPath("$.assignedAt").isNotEmpty())
			.andExpect(jsonPath("$.code").doesNotExist());

		List<String> stored = this.jdbc.queryForList("select code_ciphertext from verification_codes", String.class);
		assertThat(stored).hasSize(2).doesNotHaveDuplicates().allMatch((code) -> code.length() > 60);
	}

	@RepeatedTest(5)
	void onlyOneOfTwoDriversSucceeds() throws Exception {
		create().andExpect(status().isCreated());

		assertThat(together(() -> accept(KARIM).andReturn().getResponse().getStatus(),
				() -> accept(NADIA).andReturn().getResponse().getStatus()))
			.containsExactlyInAnyOrder(200, 409);
		assertThat(count("verification_codes")).isEqualTo(2);
	}

	@Test
	void secondDriverIsRefusedAndTheFirstCanRepeat() throws Exception {
		create().andExpect(status().isCreated());
		accept(KARIM).andExpect(status().isOk());
		String code = code(SALMA, "PICKUP");

		accept(NADIA).andExpect(status().isConflict())
			.andExpect(jsonPath("$.code").value("DELIVERY_ALREADY_ASSIGNED"));
		accept(KARIM).andExpect(status().isOk());
		assertThat(code(SALMA, "PICKUP")).isEqualTo(code);
	}

	@Test
	void driverMustBeApprovedAvailableAndActive() throws Exception {
		create().andExpect(status().isCreated());
		call(patch(path("/accept")), KARIM, "MEMBER").andExpect(status().isForbidden())
			.andExpect(jsonPath("$.code").value("ACCESS_DENIED"));
		accept(OTHER).andExpect(status().isForbidden()).andExpect(jsonPath("$.code").value("DRIVER_NOT_APPROVED"));
		SERVICES.addDriver(KARIM_DRIVER, KARIM, false, false, true);
		accept(KARIM).andExpect(status().isForbidden()).andExpect(jsonPath("$.code").value("DRIVER_NOT_APPROVED"));
		SERVICES.addDriver(KARIM_DRIVER, KARIM, true, false, true);
		accept(KARIM).andExpect(status().isConflict()).andExpect(jsonPath("$.code").value("DRIVER_UNAVAILABLE"));
		SERVICES.addAccount(KARIM, "Karim Alaoui", false);
		accept(KARIM).andExpect(status().isForbidden()).andExpect(jsonPath("$.code").value("ACCOUNT_INACTIVE"));
		assertThat(deliveryStatus()).isEqualTo("PENDING");
	}

	@Test
	void participantCannotTransportTheBook() throws Exception {
		SERVICES.addDriver(UUID.randomUUID(), YOUSSEF, true, true, true);
		create().andExpect(status().isCreated());

		accept(YOUSSEF).andExpect(status().isForbidden()).andExpect(jsonPath("$.code").value("ACCESS_DENIED"));
		call(get("/api/v1/deliveries/available"), YOUSSEF, "MEMBER", "DRIVER")
			.andExpect(jsonPath("$.totalElements").value(0));
	}

	@Test
	void cancelledOrUnknownDeliveryCannotBeAccepted() throws Exception {
		accept(KARIM).andExpect(status().isNotFound());
		create().andExpect(status().isCreated());
		this.jdbc.update("update deliveries set status = 'CANCELLED'");
		accept(KARIM).andExpect(status().isConflict()).andExpect(jsonPath("$.code").value("INVALID_DELIVERY_STATE"));
	}

	@Test
	void refusalChangesNothing() throws Exception {
		create().andExpect(status().isCreated());
		call(post(path("/refuse")), KARIM, "MEMBER", "DRIVER").andExpect(status().isNoContent());

		assertThat(deliveryStatus()).isEqualTo("PENDING");
		call(get("/api/v1/deliveries/available"), NADIA, "MEMBER", "DRIVER")
			.andExpect(jsonPath("$.content[*].id").value(hasItem(DELIVERY.toString())));
		call(post(path("/refuse")), YOUSSEF, "MEMBER").andExpect(status().isForbidden());
	}

	// Cancellation

	@Test
	void borrowerCancelsBeforeTheAssignment() throws Exception {
		create().andExpect(status().isCreated());
		for (int i = 0; i < 2; i++) { // The same request can be sent again.
			cancel(YOUSSEF).andExpect(status().isOk())
				.andExpect(jsonPath("$.status").value("CANCELLED"))
				.andExpect(jsonPath("$.paymentStatus").value("PENDING"));
		}
		assertThat(SERVICES.syncs).hasSize(2);
		assertThat(SERVICES.syncs.getLast()).contains("\"DELIVERY_CANCELLED\"", DELIVERY.toString());

		call(get("/api/v1/deliveries/available"), KARIM, "MEMBER", "DRIVER")
			.andExpect(jsonPath("$.totalElements").value(0));
		accept(KARIM).andExpect(status().isConflict());
		create(YOUSSEF, UUID.randomUUID(), Map.of()).andExpect(status().isCreated());
	}

	@Test
	void onlyTheBorrowerCancels() throws Exception {
		cancel(YOUSSEF).andExpect(status().isNotFound());
		create().andExpect(status().isCreated());
		cancel(SALMA).andExpect(status().isForbidden()).andExpect(jsonPath("$.code").value("ACCESS_DENIED"));
		cancel(OTHER).andExpect(status().isNotFound());
		cancel(KARIM).andExpect(status().isNotFound());
		call(patch(path("/cancel")), ADMIN, "ADMIN").andExpect(status().isForbidden());
		SERVICES.addAccount(YOUSSEF, "Youssef Amrani", false);
		cancel(YOUSSEF).andExpect(status().isForbidden()).andExpect(jsonPath("$.code").value("ACCOUNT_INACTIVE"));
		assertThat(deliveryStatus()).isEqualTo("PENDING");
	}

	@ParameterizedTest
	@ValueSource(strings = { "ASSIGNED", "PICKED_UP", "IN_TRANSIT", "DELIVERED", "COMPLETED", "FAILED" })
	void acceptedDeliveryCannotBeCancelled(String status) throws Exception {
		create().andExpect(status().isCreated());
		accept(KARIM).andExpect(status().isOk());
		this.jdbc.update("update deliveries set status = ?", status);

		cancel(YOUSSEF).andExpect(status().isConflict()).andExpect(jsonPath("$.code").value("INVALID_DELIVERY_STATE"));
		assertThat(deliveryStatus()).isEqualTo(status);
		assertThat(SERVICES.syncs).hasSize(1);
	}

	@RepeatedTest(5)
	void deliveryIsEitherAcceptedOrCancelled() throws Exception {
		create().andExpect(status().isCreated());

		assertThat(together(() -> accept(KARIM).andReturn().getResponse().getStatus(),
				() -> cancel(YOUSSEF).andReturn().getResponse().getStatus()))
			.containsExactlyInAnyOrder(200, 409);
		boolean isCancelled = deliveryStatus().equals("CANCELLED");
		assertThat(count("verification_codes")).isEqualTo(isCancelled ? 0 : 2);
		assertThat(count("pending_sync")).isEqualTo(isCancelled ? 2 : 1);
	}

	@Test
	void cancellationWaitsForBookServiceAfterTheCreation() throws Exception {
		SERVICES.answerSyncsWith(500);
		create().andExpect(status().isCreated());
		cancel(YOUSSEF).andExpect(status().isOk());

		SERVICES.syncs.clear();
		SERVICES.answerSyncsWith(204);
		this.jdbc.update("update pending_sync set next_retry_at = now() - interval '1 second'");
		this.sync.sendDue();
		assertThat(SERVICES.syncs).hasSize(2);
		assertThat(SERVICES.syncs.getFirst()).contains("\"DELIVERY_CREATED\"");
		assertThat(SERVICES.syncs.getLast()).contains("\"DELIVERY_CANCELLED\"");
	}

	// Reading

	@Test
	void availableDeliveriesHideAddressesAndNames() throws Exception {
		create().andExpect(status().isCreated());

		String answer = call(get("/api/v1/deliveries/available"), KARIM, "MEMBER", "DRIVER").andExpect(status().isOk())
			.andExpect(jsonPath("$.content", hasSize(1)))
			.andExpect(jsonPath("$.content[0].length()").value(7))
			.andExpect(jsonPath("$.content[0].type").value("OUTBOUND"))
			.andExpect(jsonPath("$.content[0].proposedPrice").value("15.00"))
			.andExpect(jsonPath("$.content[0].currency").value("MAD"))
			.andExpect(jsonPath("$.content[0].pickupCityOrArea").value("Fès"))
			.andExpect(jsonPath("$.content[0].destinationCityOrArea").value("Rabat"))
			.andExpect(jsonPath("$.content[0].status").value("PENDING"))
			.andReturn()
			.getResponse()
			.getContentAsString(StandardCharsets.UTF_8);
		assertThat(answer).doesNotContain("Batouta", "Menzah", "Salma", "Youssef", SALMA.toString());
	}

	@Test
	void availableDeliveriesNeedAnAvailableDriver() throws Exception {
		create().andExpect(status().isCreated());
		call(get("/api/v1/deliveries/available"), YOUSSEF, "MEMBER").andExpect(status().isForbidden());
		SERVICES.addDriver(KARIM_DRIVER, KARIM, true, false, true);
		call(get("/api/v1/deliveries/available"), KARIM, "MEMBER", "DRIVER").andExpect(status().isConflict())
			.andExpect(jsonPath("$.code").value("DRIVER_UNAVAILABLE"));
		accept(NADIA).andExpect(status().isOk());
		call(get("/api/v1/deliveries/available"), NADIA, "MEMBER", "DRIVER")
			.andExpect(jsonPath("$.totalElements").value(0));
	}

	@Test
	void detailDependsOnTheReader() throws Exception {
		create().andExpect(status().isCreated());
		for (UUID participant : List.of(SALMA, YOUSSEF)) {
			call(get(path("")), participant, "MEMBER").andExpect(status().isOk())
				.andExpect(jsonPath("$.pickupAddress").isNotEmpty());
		}
		call(get(path("")), ADMIN, "ADMIN").andExpect(jsonPath("$.pickupAddress").isNotEmpty());
		call(get(path("")), OTHER, "MEMBER").andExpect(status().isNotFound());
		call(get(path("")), KARIM, "MEMBER", "DRIVER").andExpect(status().isOk())
			.andExpect(jsonPath("$.length()").value(7))
			.andExpect(content().string(not(containsString("Batouta"))));

		accept(KARIM).andExpect(status().isOk());
		call(get(path("")), KARIM, "MEMBER", "DRIVER").andExpect(jsonPath("$.pickupAddress").isNotEmpty());
		call(get(path("")), NADIA, "MEMBER", "DRIVER").andExpect(status().isNotFound());
	}

	@Test
	void listKeepsTheMemberAndDriverSidesApart() throws Exception {
		create().andExpect(status().isCreated());
		accept(KARIM).andExpect(status().isOk());

		for (UUID participant : List.of(SALMA, YOUSSEF)) {
			list("", participant, "MEMBER").andExpect(jsonPath("$.content[*].id").value(hasItem(DELIVERY.toString())));
		}
		list("?status=PENDING&status=FAILED", YOUSSEF, "MEMBER").andExpect(jsonPath("$.totalElements").value(0));
		list("?status=ASSIGNED", YOUSSEF, "MEMBER").andExpect(jsonPath("$.totalElements").value(1));
		list("", OTHER, "MEMBER").andExpect(jsonPath("$.totalElements").value(0));
		list("", KARIM, "MEMBER", "DRIVER").andExpect(jsonPath("$.totalElements").value(0));
		list("?scope=driver", KARIM, "MEMBER", "DRIVER").andExpect(jsonPath("$.totalElements").value(1));
		list("?scope=driver", NADIA, "MEMBER", "DRIVER").andExpect(jsonPath("$.totalElements").value(0));
		list("?scope=driver", OTHER, "MEMBER").andExpect(status().isForbidden());
		list("?scope=all", KARIM, "MEMBER", "DRIVER").andExpect(status().isBadRequest());
	}

	// Codes

	@Test
	void eachMemberReadsOnlyTheirOwnCode() throws Exception {
		create().andExpect(status().isCreated());
		getCode(SALMA, "PICKUP", "MEMBER").andExpect(status().isConflict())
			.andExpect(jsonPath("$.code").value("INVALID_DELIVERY_STATE"));
		accept(KARIM).andExpect(status().isOk());

		getCode(SALMA, "PICKUP", "MEMBER").andExpect(status().isOk())
			.andExpect(jsonPath("$.operation").value("PICKUP"))
			.andExpect(jsonPath("$.code").value(matchesPattern("\\d{6}")));
		getCode(YOUSSEF, "DELIVERY", "MEMBER").andExpect(status().isOk());
		assertThat(code(SALMA, "PICKUP")).isNotEqualTo(code(YOUSSEF, "DELIVERY"));

		getCode(SALMA, "DELIVERY", "MEMBER").andExpect(status().isForbidden());
		getCode(YOUSSEF, "PICKUP", "MEMBER").andExpect(status().isForbidden());
		getCode(KARIM, "PICKUP", "MEMBER", "DRIVER").andExpect(status().isNotFound());
		getCode(OTHER, "PICKUP", "MEMBER").andExpect(status().isNotFound());
		getCode(ADMIN, "PICKUP", "ADMIN").andExpect(status().isForbidden());
	}

	@Test
	void usedCodeAndCodeOfAFailedDeliveryAreNotShown() throws Exception {
		create().andExpect(status().isCreated());
		accept(KARIM).andExpect(status().isOk());
		this.jdbc.update("update verification_codes set used_at = now() where operation = 'PICKUP'");
		getCode(SALMA, "PICKUP", "MEMBER").andExpect(status().isConflict())
			.andExpect(jsonPath("$.code").value("CODE_ALREADY_USED"));
		this.jdbc.update("update deliveries set status = 'FAILED'");
		getCode(YOUSSEF, "DELIVERY", "MEMBER").andExpect(status().isConflict())
			.andExpect(jsonPath("$.code").value("INVALID_DELIVERY_STATE"));
	}

	// Tools

	private ResultActions create() throws Exception {
		return create(YOUSSEF, DELIVERY, Map.of());
	}

	private ResultActions create(UUID user, UUID key, Map<String, Object> change) throws Exception {
		return call(post("/api/v1/deliveries").header("Idempotency-Key", key)
			.contentType(MediaType.APPLICATION_JSON)
			.content(this.json.writeValueAsString(body(change))), user, "MEMBER");
	}

	private static Map<String, Object> body(Map<String, Object> change) {
		Map<String, Object> body = new HashMap<>(Map.of("borrowingId", BORROWING, "type", "OUTBOUND",
				"borrowerAddress", "El Menzah, Rabat", "proposedPrice", "15.00"));
		body.putAll(change);
		return body;
	}

	private ResultActions changePrice(String price, UUID user, String role) throws Exception {
		return call(put("/api/v1/admin/pricing").contentType(MediaType.APPLICATION_JSON)
			.content(this.json.writeValueAsString(Map.of("minimumPrice", price))), user, role);
	}

	private ResultActions accept(UUID user) throws Exception {
		return call(patch(path("/accept")), user, "MEMBER", "DRIVER");
	}

	private ResultActions cancel(UUID user) throws Exception {
		return call(patch(path("/cancel")), user, "MEMBER");
	}

	private ResultActions list(String query, UUID user, String... roles) throws Exception {
		return call(get("/api/v1/deliveries" + query), user, roles);
	}

	private ResultActions getCode(UUID user, String operation, String... roles) throws Exception {
		return call(get(path("/code")).param("operation", operation), user, roles);
	}

	private String code(UUID user, String operation) throws Exception {
		return this.json.readTree(getCode(user, operation, "MEMBER").andReturn().getResponse().getContentAsString())
			.get("code")
			.asString();
	}

	private ResultActions call(MockHttpServletRequestBuilder request, UUID user, String... roles) throws Exception {
		return this.mvc.perform(request.header("Authorization", "Bearer " + TestTokens.create(user, roles)));
	}

	private static String path(String action) {
		return "/api/v1/deliveries/" + DELIVERY + action;
	}

	private int count(String table) {
		return this.jdbc.queryForObject("select count(*) from " + table, Integer.class);
	}

	private String syncStatus() {
		return this.jdbc.queryForObject("select status from pending_sync", String.class);
	}

	private String deliveryStatus() {
		return this.jdbc.queryForObject("select status from deliveries", String.class);
	}

	private String operation(int index) {
		return this.json.readTree(SERVICES.syncs.get(index)).get("operationId").asString();
	}

	@SafeVarargs
	private static List<Integer> together(Callable<Integer>... calls) throws Exception {
		CyclicBarrier start = new CyclicBarrier(calls.length);
		List<Integer> results = new ArrayList<>();
		try (ExecutorService threads = Executors.newFixedThreadPool(calls.length)) {
			List<Future<Integer>> futures = new ArrayList<>();
			for (Callable<Integer> call : calls) {
				futures.add(threads.submit(() -> {
					start.await();
					return call.call();
				}));
			}
			for (Future<Integer> future : futures) {
				results.add(future.get());
			}
		}
		return results;
	}

}
