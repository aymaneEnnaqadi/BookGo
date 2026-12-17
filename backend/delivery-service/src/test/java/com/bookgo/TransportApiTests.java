package com.bookgo;

import static org.assertj.core.api.Assertions.assertThat;
import static org.hamcrest.Matchers.nullValue;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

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
import org.junit.jupiter.api.extension.ExtendWith;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.CsvSource;
import org.junit.jupiter.params.provider.ValueSource;
import tools.jackson.databind.json.JsonMapper;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.system.CapturedOutput;
import org.springframework.boot.test.system.OutputCaptureExtension;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.context.annotation.Import;
import org.springframework.http.MediaType;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultActions;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;

/** The steps after the assignment, through the real security filters and database. The other services are simulated. */
@SpringBootTest
@AutoConfigureMockMvc
@Import(TestDatabase.class)
@ExtendWith(OutputCaptureExtension.class)
class TransportApiTests {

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

	/** Youssef borrows a book of Salma. Karim accepted the delivery, and Nadia is another driver. */
	@BeforeEach
	void start() throws Exception {
		deleteAll();
		SERVICES.reset();
		SERVICES.addAccount(SALMA, "Salma Bennani", true);
		SERVICES.addAccount(YOUSSEF, "Youssef Amrani", true);
		SERVICES.addAccount(KARIM, "Karim Alaoui", true);
		SERVICES.addDriver(KARIM_DRIVER, KARIM, true, true, true);
		SERVICES.addDriver(NADIA_DRIVER, NADIA, true, true, true);
		SERVICES.addBorrowing(BORROWING, SALMA, YOUSSEF);
		assign("OUTBOUND");
	}

	private void deleteAll() {
		for (String table : List.of("incidents", "pending_sync", "payments", "verification_codes", "deliveries")) {
			this.jdbc.update("delete from " + table);
		}
	}

	private void assign(String type) throws Exception {
		String body = this.json.writeValueAsString(Map.of("borrowingId", BORROWING, "type", type, "borrowerAddress",
				"El Menzah, Rabat", "proposedPrice", "15.00"));
		call(post("/api/v1/deliveries").header("Idempotency-Key", DELIVERY)
			.contentType(MediaType.APPLICATION_JSON)
			.content(body), YOUSSEF, "MEMBER").andExpect(status().isCreated());
		call(patch(path("/accept")), KARIM, "MEMBER", "DRIVER").andExpect(status().isOk());
		SERVICES.syncs.clear();
	}

	// The whole way

	@Test
	void driverTransportsTheBookThenRecordsThePayment() throws Exception {
		verify("pickup", code(SALMA, "PICKUP")).andExpect(status().isOk())
			.andExpect(jsonPath("$.status").value("PICKED_UP"))
			.andExpect(jsonPath("$.pickedUpAt").isNotEmpty())
			.andExpect(jsonPath("$.code").doesNotExist());
		step("start").andExpect(status().isOk()).andExpect(jsonPath("$.status").value("IN_TRANSIT"));
		assertThat(SERVICES.syncs).isEmpty();

		verify("delivery", code(YOUSSEF, "DELIVERY")).andExpect(status().isOk())
			.andExpect(jsonPath("$.status").value("DELIVERED"))
			.andExpect(jsonPath("$.deliveredAt").isNotEmpty())
			.andExpect(jsonPath("$.paymentStatus").value("PENDING"));
		// The borrowing starts now, before the payment.
		assertThat(SERVICES.syncs).singleElement()
			.asString()
			.contains(DELIVERY.toString(), "\"OUTBOUND_RECEIVED\"", "\"OUTBOUND\"");

		step("payment").andExpect(status().isOk())
			.andExpect(jsonPath("$.status").value("COMPLETED"))
			.andExpect(jsonPath("$.paymentStatus").value("PAID"))
			.andExpect(jsonPath("$.completedAt").isNotEmpty())
			.andExpect(jsonPath("$.failureReason").value(nullValue()));
		assertThat(this.jdbc.queryForObject("select amount::text from payments where paid_at is not null",
				String.class)).isEqualTo("15.00");
		assertThat(SERVICES.syncs).hasSize(1);
	}

	@Test
	void returnEndsTheBorrowing() throws Exception {
		deleteAll();
		assign("RETURN");
		// The borrower gives the book back, so the codes change hands.
		verify("pickup", code(YOUSSEF, "PICKUP")).andExpect(status().isOk());
		step("start").andExpect(status().isOk());
		verify("delivery", code(SALMA, "DELIVERY")).andExpect(status().isOk());

		assertThat(SERVICES.syncs).singleElement().asString().contains("\"RETURN_RECEIVED\"", "\"RETURN\"");
		// The borrower still pays, even if the book is now with its owner.
		step("payment").andExpect(status().isOk())
			.andExpect(jsonPath("$.status").value("COMPLETED"))
			.andExpect(jsonPath("$.payerId").value(YOUSSEF.toString()));
		assertThat(paid()).isEqualTo(1);
	}

	@Test
	void handoverIsKeptWhenBookServiceIsStopped() throws Exception {
		moveTo("IN_TRANSIT");
		SERVICES.answerSyncsWith(500);
		verify("delivery", code(YOUSSEF, "DELIVERY")).andExpect(status().isOk())
			.andExpect(jsonPath("$.status").value("DELIVERED"));
		step("payment").andExpect(status().isOk());

		SERVICES.answerSyncsWith(204);
		this.jdbc.update("update pending_sync set next_retry_at = now() - interval '1 second' where status = 'PENDING'");
		this.sync.sendDue();
		this.sync.sendDue();
		assertThat(SERVICES.syncs).hasSize(2).allMatch((event) -> event.contains("OUTBOUND_RECEIVED"));
		assertThat(this.jdbc.queryForList("select distinct status from pending_sync", String.class))
			.containsExactly("PROCESSED");
	}

	// Order

	@ParameterizedTest
	@CsvSource({ "PICKED_UP", "IN_TRANSIT", "DELIVERED", "COMPLETED", "FAILED" })
	void pickupIsPossibleOnlyOnceAssigned(String status) throws Exception {
		String code = code(SALMA, "PICKUP");
		moveTo(status);
		refuse(verify("pickup", code), 409, "INVALID_DELIVERY_STATE", status);
		assertThat(failedAttempts("PICKUP")).isZero();
	}

	@ParameterizedTest
	@CsvSource({ "ASSIGNED", "PICKED_UP", "DELIVERED", "COMPLETED", "FAILED" })
	void handoverIsPossibleOnlyDuringTheTransport(String status) throws Exception {
		String code = code(YOUSSEF, "DELIVERY");
		moveTo(status);
		refuse(verify("delivery", code), 409, "INVALID_DELIVERY_STATE", status);
		assertThat(SERVICES.syncs).isEmpty();
	}

	@ParameterizedTest
	@CsvSource({ "start,ASSIGNED", "start,DELIVERED", "start,COMPLETED", "start,FAILED", "payment,ASSIGNED",
			"payment,PICKED_UP", "payment,IN_TRANSIT", "payment,FAILED" })
	void stepsFollowTheirOrder(String action, String status) throws Exception {
		moveTo(status);
		refuse(step(action), 409, "INVALID_DELIVERY_STATE", status);
		assertThat(paid()).isZero();
	}

	@Test
	void repeatedStepChangesNothing() throws Exception {
		moveTo("PICKED_UP");
		step("start").andExpect(status().isOk());
		step("start").andExpect(status().isOk()).andExpect(jsonPath("$.status").value("IN_TRANSIT"));

		moveTo("DELIVERED");
		step("payment").andExpect(status().isOk());
		String first = this.jdbc.queryForObject("select paid_at::text from payments", String.class);
		step("payment").andExpect(status().isOk()).andExpect(jsonPath("$.status").value("COMPLETED"));
		assertThat(this.jdbc.queryForObject("select paid_at::text from payments", String.class)).isEqualTo(first);
	}

	// Codes

	@Test
	void codeOfTheOtherHandoverIsWrong() throws Exception {
		refuse(verify("pickup", code(YOUSSEF, "DELIVERY")), 400, "INVALID_CODE", "ASSIGNED");
	}

	@Test
	void codeServesOnce() throws Exception {
		String code = code(SALMA, "PICKUP");
		verify("pickup", code).andExpect(status().isOk());
		refuse(verify("pickup", code), 409, "CODE_ALREADY_USED", "PICKED_UP");
	}

	@ParameterizedTest
	@CsvSource({ "pickup,PICKUP,ASSIGNED", "delivery,DELIVERY,IN_TRANSIT" })
	void fifthWrongCodeBlocksTheRightOne(String action, String operation, String status) throws Exception {
		moveTo(status);
		UUID holder = operation.equals("PICKUP") ? SALMA : YOUSSEF;
		String right = code(holder, operation);
		for (String left : List.of("4 essais", "3 essais", "2 essais", "1 essai")) {
			refuse(verify(action, wrong(right)), 400, "INVALID_CODE", status)
				.andExpect(jsonPath("$.message").value("Code incorrect. Il vous reste " + left + "."));
		}
		refuse(verify(action, wrong(right)), 429, "CODE_ATTEMPTS_EXCEEDED", status);
		refuse(verify(action, right), 429, "CODE_ATTEMPTS_EXCEEDED", status);

		assertThat(failedAttempts(operation)).isEqualTo(5);
		call(get(path("/code")).param("operation", operation), holder, "MEMBER")
			.andExpect(status().isTooManyRequests())
			.andExpect(jsonPath("$.code").value("CODE_ATTEMPTS_EXCEEDED"));
		assertThat(SERVICES.syncs).isEmpty();
		// The only way out.
		fail("Code bloqué").andExpect(status().isOk());
	}

	@Test
	void rightCodeStillWorksAfterFourMistakes() throws Exception {
		String right = code(SALMA, "PICKUP");
		for (int i = 0; i < 4; i++) {
			verify("pickup", wrong(right)).andExpect(status().isBadRequest());
		}
		verify("pickup", right).andExpect(status().isOk());
	}

	@ParameterizedTest
	@ValueSource(strings = { "", "12345", "1234567", "12345a", "١٢٣٤٥٦" })
	void badlyWrittenCodeDoesNotUseAnAttempt(String code) throws Exception {
		refuse(verify("pickup", code), 400, "VALIDATION_ERROR", "ASSIGNED")
			.andExpect(jsonPath("$.fieldErrors[0].field").value("code"));
		refuse(verify("pickup", null), 400, "VALIDATION_ERROR", "ASSIGNED");
		assertThat(failedAttempts("PICKUP")).isZero();
	}

	@Test
	void codesAreNeverLogged(CapturedOutput output) throws Exception {
		String pickup = code(SALMA, "PICKUP");
		String handover = code(YOUSSEF, "DELIVERY");
		String wrong = wrong(pickup);
		verify("pickup", wrong).andExpect(status().isBadRequest());
		verify("pickup", pickup).andExpect(status().isOk());
		step("start").andExpect(status().isOk());
		verify("delivery", handover).andExpect(status().isOk());

		assertThat(output).contains("INVALID_CODE");
		for (String code : List.of(pickup, handover, wrong)) {
			assertThat(output.getAll()).doesNotContainPattern("(?<![0-9a-f-])" + code + "(?![0-9a-f-])");
		}
	}

	// At the same time

	@RepeatedTest(5)
	void sameCodeTwiceAtTheSameTimeServesOnce() throws Exception {
		moveTo("IN_TRANSIT");
		String code = code(YOUSSEF, "DELIVERY");
		Callable<Integer> request = () -> verify("delivery", code).andReturn().getResponse().getStatus();

		assertThat(together(request, request)).containsExactlyInAnyOrder(200, 409);
		assertThat(this.jdbc.queryForObject("select count(*) from pending_sync where event_type = 'OUTBOUND_RECEIVED'",
				Integer.class)).isEqualTo(1);
	}

	@RepeatedTest(5)
	void wrongCodesAtTheSameTimeAreAllCounted() throws Exception {
		String wrong = wrong(code(SALMA, "PICKUP"));
		Callable<Integer> request = () -> verify("pickup", wrong).andReturn().getResponse().getStatus();

		assertThat(together(request, request, request)).containsExactly(400, 400, 400);
		assertThat(failedAttempts("PICKUP")).isEqualTo(3);
	}

	@RepeatedTest(5)
	void paymentTwiceAtTheSameTimeIsRecordedOnce() throws Exception {
		moveTo("DELIVERED");
		Callable<String> request = () -> step("payment").andExpect(status().isOk())
			.andReturn()
			.getResponse()
			.getContentAsString();

		List<String> answers = together(request, request);
		assertThat(this.json.readTree(answers.get(0)).get("status").asString()).isEqualTo("COMPLETED");
		assertThat(this.json.readTree(answers.get(1)).get("status").asString()).isEqualTo("COMPLETED");
		assertThat(paid()).isEqualTo(1);
		assertThat(this.jdbc.queryForObject("select count(*) from payments", Integer.class)).isEqualTo(1);
	}

	// Failure

	@ParameterizedTest
	@ValueSource(strings = { "ASSIGNED", "PICKED_UP", "IN_TRANSIT" })
	void failureKeepsTheBookUnavailable(String status) throws Exception {
		moveTo(status);
		fail("  Le destinataire est absent. ").andExpect(status().isOk())
			.andExpect(jsonPath("$.status").value("FAILED"))
			.andExpect(jsonPath("$.failureReason").value("Le destinataire est absent."));
		fail("Autre motif").andExpect(status().isOk())
			.andExpect(jsonPath("$.failureReason").value("Le destinataire est absent."));

		for (UUID member : List.of(SALMA, YOUSSEF)) {
			call(get(path("")), member, "MEMBER")
				.andExpect(jsonPath("$.failureReason").value("Le destinataire est absent."));
		}
		this.sync.sendDue();
		assertThat(SERVICES.syncs).isEmpty();
		assertThat(paid()).isZero();
	}

	@ParameterizedTest
	@ValueSource(strings = { "DELIVERED", "COMPLETED" })
	void deliveredBookCannotFail(String status) throws Exception {
		moveTo(status);
		refuse(fail("Trop tard"), 409, "INVALID_DELIVERY_STATE", status);
	}

	@Test
	void failureNeedsAReason() throws Exception {
		for (String reason : new String[] { null, "  ", "a".repeat(501) }) {
			refuse(fail(reason), 400, "VALIDATION_ERROR", "ASSIGNED")
				.andExpect(jsonPath("$.fieldErrors[0].field").value("reason"));
		}
		fail("a".repeat(500)).andExpect(status().isOk());
	}

	// Access

	@ParameterizedTest
	@ValueSource(strings = { "verify-pickup", "start", "verify-delivery", "payment", "failure" })
	void onlyTheAssignedDriverActs(String action) throws Exception {
		refuse(act(action, NADIA, "MEMBER", "DRIVER"), 404, "NOT_FOUND", "ASSIGNED");
		refuse(act(action, OTHER, "MEMBER", "DRIVER"), 404, "NOT_FOUND", "ASSIGNED");
		refuse(act(action, SALMA, "MEMBER", "DRIVER"), 403, "ACCESS_DENIED", "ASSIGNED");
		refuse(act(action, YOUSSEF, "MEMBER"), 403, "ACCESS_DENIED", "ASSIGNED");
		refuse(act(action, ADMIN, "ADMIN"), 403, "ACCESS_DENIED", "ASSIGNED");
		assertThat(failedAttempts("PICKUP")).isZero();

		deleteAll();
		act(action, KARIM, "MEMBER", "DRIVER").andExpect(status().isNotFound());
	}

	@Test
	void driverFinishesEvenWhenUnavailableOrSuspended() throws Exception {
		SERVICES.addDriver(KARIM_DRIVER, KARIM, true, false, false);
		SERVICES.addAccount(KARIM, "Karim Alaoui", false);
		verify("pickup", code(SALMA, "PICKUP")).andExpect(status().isOk());
		step("start").andExpect(status().isOk());
	}

	@Test
	void historyHasTheFinishedDeliveries() throws Exception {
		String history = "/api/v1/deliveries?scope=driver&status=COMPLETED&status=FAILED";
		call(get(history), KARIM, "MEMBER", "DRIVER").andExpect(jsonPath("$.totalElements").value(0));
		for (String status : List.of("COMPLETED", "FAILED")) {
			moveTo(status);
			call(get(history), KARIM, "MEMBER", "DRIVER").andExpect(jsonPath("$.totalElements").value(1))
				.andExpect(jsonPath("$.content[0].status").value(status))
				.andExpect(jsonPath("$.content[0].proposedPrice").value("15.00"));
		}
	}

	// Tools

	private ResultActions verify(String handover, String code) throws Exception {
		Map<String, Object> body = new HashMap<>();
		body.put("code", code);
		return send("verify-" + handover, body, KARIM, "MEMBER", "DRIVER");
	}

	private ResultActions fail(String reason) throws Exception {
		Map<String, Object> body = new HashMap<>();
		body.put("reason", reason);
		return send("failure", body, KARIM, "MEMBER", "DRIVER");
	}

	private ResultActions step(String action) throws Exception {
		return act(action, KARIM, "MEMBER", "DRIVER");
	}

	/** A body for every route: those that need none ignore it. */
	private ResultActions act(String action, UUID user, String... roles) throws Exception {
		return send(action, Map.of("code", "000000", "reason", "Motif"), user, roles);
	}

	private ResultActions send(String action, Map<String, Object> body, UUID user, String... roles) throws Exception {
		MockHttpServletRequestBuilder request = action.equals("start") ? patch(path("/start"))
				: post(path("/" + action));
		return call(request.contentType(MediaType.APPLICATION_JSON).content(this.json.writeValueAsString(body)), user,
				roles);
	}

	private ResultActions refuse(ResultActions answer, int status, String code, String unchanged) throws Exception {
		answer.andExpect(status().is(status)).andExpect(jsonPath("$.code").value(code));
		assertThat(this.jdbc.queryForObject("select status from deliveries", String.class)).isEqualTo(unchanged);
		return answer;
	}

	/** Goes to a status without the previous steps. */
	private void moveTo(String status) {
		this.jdbc.update("update deliveries set status = ?", status);
	}

	private String code(UUID holder, String operation) throws Exception {
		String answer = call(get(path("/code")).param("operation", operation), holder, "MEMBER")
			.andExpect(status().isOk())
			.andReturn()
			.getResponse()
			.getContentAsString();
		return this.json.readTree(answer).get("code").asString();
	}

	private static String wrong(String code) {
		return "%06d".formatted((Integer.parseInt(code) + 1) % 1_000_000);
	}

	private int failedAttempts(String operation) {
		return this.jdbc.queryForObject("select failed_attempts from verification_codes where operation = ?",
				Integer.class, operation);
	}

	private int paid() {
		return this.jdbc.queryForObject("select count(*) from payments where status = 'PAID'", Integer.class);
	}

	private ResultActions call(MockHttpServletRequestBuilder request, UUID user, String... roles) throws Exception {
		return this.mvc.perform(request.header("Authorization", "Bearer " + TestTokens.create(user, roles)));
	}

	private static String path(String action) {
		return "/api/v1/deliveries/" + DELIVERY + action;
	}

	@SafeVarargs
	private static <T> List<T> together(Callable<T>... calls) throws Exception {
		CyclicBarrier start = new CyclicBarrier(calls.length);
		List<T> results = new ArrayList<>();
		try (ExecutorService threads = Executors.newFixedThreadPool(calls.length)) {
			List<Future<T>> futures = new ArrayList<>();
			for (Callable<T> call : calls) {
				futures.add(threads.submit(() -> {
					start.await();
					return call.call();
				}));
			}
			for (Future<T> future : futures) {
				results.add(future.get());
			}
		}
		return results;
	}

}
