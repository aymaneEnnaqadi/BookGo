package com.bookgo;

import static org.assertj.core.api.Assertions.assertThat;
import static org.hamcrest.Matchers.contains;
import static org.hamcrest.Matchers.containsInAnyOrder;
import static org.hamcrest.Matchers.containsString;
import static org.hamcrest.Matchers.nullValue;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.time.Duration;
import java.time.Instant;
import java.sql.Timestamp;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.concurrent.Callable;
import java.util.concurrent.CyclicBarrier;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.function.Supplier;

import org.junit.jupiter.api.AfterAll;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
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

/** The deliveries and the reports seen by an administrator (A03, A05). user-service is simulated. */
@SpringBootTest
@AutoConfigureMockMvc
@Import(TestDatabase.class)
class AdminApiTests {

	private static final UUID SALMA = UUID.fromString("10000000-0000-4000-8000-000000000001");

	private static final UUID YOUSSEF = UUID.fromString("10000000-0000-4000-8000-000000000002");

	private static final UUID KARIM = UUID.fromString("10000000-0000-4000-8000-000000000004");

	private static final UUID ADMIN = UUID.fromString("10000000-0000-4000-8000-000000000006");

	private static final UUID KARIM_DRIVER = UUID.fromString("50000000-0000-4000-8000-000000000004");

	private static final UUID BORROWING = UUID.fromString("30000000-0000-4000-8000-000000000001");

	private static final UUID OTHER_BORROWING = UUID.fromString("30000000-0000-4000-8000-000000000002");

	private static final UUID OUTBOUND = UUID.fromString("40000000-0000-4000-8000-000000000001");

	private static final UUID RETURN = UUID.fromString("40000000-0000-4000-8000-000000000002");

	private static final UUID OTHER = UUID.fromString("40000000-0000-4000-8000-000000000003");

	private static final UUID BY_SALMA = UUID.fromString("60000000-0000-4000-8000-000000000001");

	private static final UUID BY_YOUSSEF = UUID.fromString("60000000-0000-4000-8000-000000000002");

	private static final UUID BY_KARIM = UUID.fromString("60000000-0000-4000-8000-000000000003");

	private static final FakeServices SERVICES = new FakeServices();

	@Autowired
	private MockMvc mvc;

	@Autowired
	private JdbcTemplate jdbc;

	@Autowired
	private JsonMapper json;

	@DynamicPropertySource
	static void services(DynamicPropertyRegistry properties) {
		properties.add("spring.cloud.discovery.client.simple.instances.user-service[0].uri", SERVICES::url);
	}

	@AfterAll
	static void stopServices() {
		SERVICES.stop();
	}

	/**
	 * Karim brought a book of Salma to Youssef and was paid; its return waits for a driver. Another loan has a driver on
	 * the way.
	 */
	@BeforeEach
	void start() {
		for (String table : List.of("incidents", "pending_sync", "payments", "verification_codes", "deliveries")) {
			this.jdbc.update("delete from " + table);
		}
		SERVICES.reset();
		SERVICES.addAccount(ADMIN, "Admin", true);
		addDelivery(OUTBOUND, BORROWING, "OUTBOUND", SALMA, YOUSSEF, KARIM_DRIVER, "COMPLETED", 3);
		this.jdbc.update("update payments set status = 'PAID', paid_at = now() where delivery_id = ?", OUTBOUND);
		addDelivery(RETURN, BORROWING, "RETURN", YOUSSEF, SALMA, null, "PENDING", 1);
		addDelivery(OTHER, OTHER_BORROWING, "OUTBOUND", SALMA, YOUSSEF, KARIM_DRIVER, "ASSIGNED", 2);
	}

	// Deliveries (A03)

	@Test
	void adminSeesEveryDeliveryNewestFirstWithoutCodes() throws Exception {
		admin(get("/api/v1/admin/deliveries")).andExpect(status().isOk())
			.andExpect(jsonPath("$.totalElements").value(3))
			.andExpect(jsonPath("$.content[*].id", contains(RETURN.toString(), OTHER.toString(), OUTBOUND.toString())))
			// A full DeliveryDto, whose fields never include a code.
			.andExpect(jsonPath("$.content[2].length()").value(24))
			.andExpect(jsonPath("$.content[2].driverName").value("Karim Alaoui"))
			.andExpect(jsonPath("$.content[2].pickupAddress").value("12, rue Ibn Batouta, Fès"))
			.andExpect(jsonPath("$.content[2].proposedPrice").value("15.00"))
			.andExpect(jsonPath("$.content[2].paymentStatus").value("PAID"))
			.andExpect(jsonPath("$.content[0].paymentStatus").value("PENDING"))
			.andExpect(jsonPath("$.content[0].driverId").value(nullValue()));
	}

	@Test
	void adminFiltersDeliveries() throws Exception {
		admin(get("/api/v1/admin/deliveries?status=COMPLETED&status=ASSIGNED"))
			.andExpect(jsonPath("$.content[*].id", contains(OTHER.toString(), OUTBOUND.toString())));
		admin(get("/api/v1/admin/deliveries?type=RETURN"))
			.andExpect(jsonPath("$.content[*].id", contains(RETURN.toString())));
		admin(get("/api/v1/admin/deliveries?type=OUTBOUND&status=PENDING")).andExpect(jsonPath("$.totalElements").value(0));
		admin(get("/api/v1/admin/deliveries?size=1&page=1"))
			.andExpect(jsonPath("$.content[*].id", contains(OTHER.toString())))
			.andExpect(jsonPath("$.totalElements").value(3));
		for (String invalid : List.of("size=101", "page=-1", "status=LOST", "type=BOTH")) {
			admin(get("/api/v1/admin/deliveries?" + invalid)).andExpect(status().isBadRequest())
				.andExpect(jsonPath("$.code").value("INVALID_REQUEST"));
		}
	}

	// Reports (A05)

	@Test
	void adminSeesOpenReportsFirstWithTheirAuthor() throws Exception {
		addReports();

		admin(get("/api/v1/admin/incidents")).andExpect(status().isOk())
			.andExpect(jsonPath("$.totalElements").value(3))
			.andExpect(jsonPath("$.content[*].id",
					contains(BY_KARIM.toString(), BY_YOUSSEF.toString(), BY_SALMA.toString())))
			.andExpect(jsonPath("$.content[*].reporterName", contains("Karim Alaoui", "Youssef Amrani", "Salma Bennani")))
			.andExpect(jsonPath("$.content[*].reporterRole", contains("DRIVER", "BORROWER", "OWNER")))
			.andExpect(jsonPath("$.content[*].bookTitle", contains("Atomic Habits", "Atomic Habits", "Atomic Habits")))
			.andExpect(jsonPath("$.content[0].length()").value(13))
			.andExpect(jsonPath("$.content[0].reporterId").value(KARIM.toString()))
			.andExpect(jsonPath("$.content[0].deliveryId").value(OUTBOUND.toString()))
			.andExpect(jsonPath("$.content[0].category").value("DELAY"))
			.andExpect(jsonPath("$.content[0].resolvedAt").value(nullValue()))
			.andExpect(jsonPath("$.content[1].deliveryId").value(nullValue()))
			.andExpect(jsonPath("$.content[2].status").value("RESOLVED"))
			.andExpect(jsonPath("$.content[2].resolution").value("Vu avec le livreur."));

		admin(get("/api/v1/admin/incidents?status=RESOLVED"))
			.andExpect(jsonPath("$.content[*].id", contains(BY_SALMA.toString())));
		admin(get("/api/v1/admin/incidents?status=OPEN&size=1&page=1"))
			.andExpect(jsonPath("$.content[*].id", contains(BY_YOUSSEF.toString())))
			.andExpect(jsonPath("$.totalElements").value(2));
		admin(get("/api/v1/admin/incidents?status=CLOSED")).andExpect(status().isBadRequest())
			.andExpect(jsonPath("$.code").value("INVALID_REQUEST"));
	}

	@Test
	void adminAnswersAReportAndItsAuthorReadsTheAnswer() throws Exception {
		addReports();

		resolve(BY_YOUSSEF, "  Le propriétaire a confirmé le retour.  ").andExpect(status().isOk())
			.andExpect(jsonPath("$.id").value(BY_YOUSSEF.toString()))
			.andExpect(jsonPath("$.status").value("RESOLVED"))
			.andExpect(jsonPath("$.resolution").value("Le propriétaire a confirmé le retour."))
			.andExpect(jsonPath("$.resolvedAt").value(containsString("Z")))
			.andExpect(jsonPath("$.reporterName").value("Youssef Amrani"));

		assertThat(this.jdbc.queryForObject("select resolved_by from incidents where id = ?", UUID.class, BY_YOUSSEF))
			.isEqualTo(ADMIN);
		call(get("/api/v1/incidents?borrowingId=" + BORROWING), YOUSSEF, "MEMBER")
			.andExpect(jsonPath("$.content[0].status").value("RESOLVED"))
			.andExpect(jsonPath("$.content[0].resolution").value("Le propriétaire a confirmé le retour."));
		// Neither the delivery nor the borrowing moves.
		assertThat(this.jdbc.queryForObject("select status from deliveries where id = ?", String.class, RETURN))
			.isEqualTo("PENDING");
		assertThat(count("pending_sync")).isZero();
	}

	@Test
	void reportIsAnsweredOnce() throws Exception {
		addReports();
		resolve(BY_KARIM, "Première réponse.").andExpect(status().isOk());

		resolve(BY_KARIM, "Seconde réponse.").andExpect(status().isConflict())
			.andExpect(jsonPath("$.code").value("INVALID_INCIDENT_STATE"));
		assertThat(resolution(BY_KARIM)).isEqualTo("Première réponse.");

		List<Integer> answers = together(() -> httpStatus(resolve(BY_YOUSSEF, "Réponse A")),
				() -> httpStatus(resolve(BY_YOUSSEF, "Réponse B")));
		assertThat(answers).containsExactlyInAnyOrder(200, 409);
		assertThat(resolution(BY_YOUSSEF)).isIn("Réponse A", "Réponse B");
	}

	@Test
	void answerIsValidated() throws Exception {
		addReports();
		for (String resolution : List.of("", "   ", "a".repeat(1001))) {
			resolve(BY_KARIM, resolution).andExpect(status().isBadRequest())
				.andExpect(jsonPath("$.code").value("VALIDATION_ERROR"))
				.andExpect(jsonPath("$.fieldErrors[0].field").value("resolution"));
		}
		resolve(UUID.randomUUID(), "Réponse").andExpect(status().isNotFound())
			.andExpect(jsonPath("$.code").value("NOT_FOUND"));
		resolve(BY_KARIM, "a".repeat(1000)).andExpect(status().isOk());
	}

	// Access

	@Test
	void onlyAnActiveAdministratorUsesTheAdministration() throws Exception {
		addReports();
		// A builder keeps the headers it is given, so each request is built again.
		List<Supplier<MockHttpServletRequestBuilder>> requests = List.of(() -> get("/api/v1/admin/deliveries"),
				() -> get("/api/v1/admin/incidents"), () -> resolveRequest(BY_KARIM, "Réponse"));

		for (Supplier<MockHttpServletRequestBuilder> request : requests) {
			call(request.get(), YOUSSEF, "MEMBER").andExpect(status().isForbidden())
				.andExpect(jsonPath("$.code").value("ACCESS_DENIED"));
			call(request.get(), KARIM, "MEMBER", "DRIVER").andExpect(status().isForbidden());
			this.mvc.perform(request.get()).andExpect(status().isUnauthorized());
		}
		SERVICES.addAccount(ADMIN, "Admin", false);
		for (Supplier<MockHttpServletRequestBuilder> request : requests) {
			call(request.get(), ADMIN, "ADMIN").andExpect(status().isForbidden())
				.andExpect(jsonPath("$.code").value("ACCOUNT_INACTIVE"));
		}
		assertThat(resolution(BY_KARIM)).isNull();
	}

	@Test
	void openApiDescribesTheRoutes() throws Exception {
		this.mvc.perform(get("/v3/api-docs"))
			.andExpect(jsonPath("$.paths['/api/v1/admin/deliveries'].get.parameters[*].name",
					containsInAnyOrder("status", "type", "page", "size")))
			.andExpect(jsonPath("$.paths['/api/v1/admin/incidents'].get.parameters[*].name",
					containsInAnyOrder("status", "page", "size")))
			.andExpect(jsonPath("$.paths['/api/v1/admin/incidents/{id}/resolve'].patch.requestBody").exists())
			.andExpect(jsonPath("$.components.schemas.AdminIncidentDto.properties.reporterRole.enum",
					contains("OWNER", "BORROWER", "DRIVER")));
	}

	// Tools

	private void addDelivery(UUID id, UUID borrowing, String type, UUID sender, UUID recipient, UUID driver,
			String status, int daysAgo) {
		boolean isReturn = "RETURN".equals(type);
		this.jdbc.update("""
				insert into deliveries (id, borrowing_id, type, sender_id, recipient_id, payer_id, driver_id, driver_name,
				book_title, sender_name, recipient_name, pickup_address, destination_address, minimum_price,
				proposed_price, status, created_at)
				values (?, ?, ?, ?, ?, ?, ?, ?, 'Atomic Habits', ?, ?, ?, ?, 10, 15, ?, ?)""", id, borrowing, type,
				sender, recipient, YOUSSEF, driver, (driver == null) ? null : "Karim Alaoui",
				isReturn ? "Youssef Amrani" : "Salma Bennani", isReturn ? "Salma Bennani" : "Youssef Amrani",
				isReturn ? "Agdal, Rabat" : "12, rue Ibn Batouta, Fès", isReturn ? "12, rue Ibn Batouta, Fès" : "Agdal, Rabat",
				status, Timestamp.from(Instant.now().minus(Duration.ofDays(daysAgo))));
		this.jdbc.update("insert into payments (id, delivery_id, amount) values (?, ?, 15)", UUID.randomUUID(), id);
	}

	/** Salma's report was answered; Youssef's is about the loan, Karim's the newest. */
	private void addReports() {
		addReport(BY_SALMA, OUTBOUND, SALMA, "BOOK_DAMAGED", 3);
		this.jdbc.update("""
				update incidents set status = 'RESOLVED', resolution = 'Vu avec le livreur.', resolved_by = ?,
				resolved_at = now() where id = ?""", ADMIN, BY_SALMA);
		addReport(BY_YOUSSEF, null, YOUSSEF, "OTHER", 2);
		addReport(BY_KARIM, OUTBOUND, KARIM, "DELAY", 1);
	}

	private void addReport(UUID id, UUID delivery, UUID reporter, String category, int hoursAgo) {
		this.jdbc.update("""
				insert into incidents (id, borrowing_id, delivery_id, reporter_id, category, description, created_at)
				values (?, ?, ?, ?, ?, 'Un problème.', ?)""", id, BORROWING, delivery, reporter, category,
				Timestamp.from(Instant.now().minus(Duration.ofHours(hoursAgo))));
	}

	private MockHttpServletRequestBuilder resolveRequest(UUID incident, String resolution) {
		return patch("/api/v1/admin/incidents/" + incident + "/resolve").contentType(MediaType.APPLICATION_JSON)
			.content(this.json.writeValueAsString(Map.of("resolution", resolution)));
	}

	private ResultActions resolve(UUID incident, String resolution) throws Exception {
		return admin(resolveRequest(incident, resolution));
	}

	private String resolution(UUID incident) {
		return this.jdbc.queryForObject("select resolution from incidents where id = ?", String.class, incident);
	}

	private int count(String table) {
		return this.jdbc.queryForObject("select count(*) from " + table, Integer.class);
	}

	private static int httpStatus(ResultActions answer) {
		return answer.andReturn().getResponse().getStatus();
	}

	/** Starts both calls at the same moment and returns their HTTP statuses. */
	private static List<Integer> together(Callable<Integer> first, Callable<Integer> second) throws Exception {
		CyclicBarrier start = new CyclicBarrier(2);
		try (ExecutorService threads = Executors.newFixedThreadPool(2)) {
			var answers = List.of(first, second).stream().map((call) -> threads.submit(() -> {
				start.await();
				return call.call();
			})).toList();
			return List.of(answers.get(0).get(), answers.get(1).get());
		}
	}

	private ResultActions admin(MockHttpServletRequestBuilder request) throws Exception {
		return call(request, ADMIN, "ADMIN");
	}

	private ResultActions call(MockHttpServletRequestBuilder request, UUID user, String... roles) throws Exception {
		return this.mvc.perform(request.header("Authorization", "Bearer " + TestTokens.create(user, roles)));
	}

}
