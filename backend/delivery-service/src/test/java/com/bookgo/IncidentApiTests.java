package com.bookgo;

import static org.assertj.core.api.Assertions.assertThat;
import static org.hamcrest.Matchers.containsString;
import static org.hamcrest.Matchers.hasSize;
import static org.hamcrest.Matchers.nullValue;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;

import org.junit.jupiter.api.AfterAll;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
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

/** The reports of problems, through the real security filters and database. user-service is simulated. */
@SpringBootTest
@AutoConfigureMockMvc
@Import(TestDatabase.class)
class IncidentApiTests {

	private static final String INCIDENTS = "/api/v1/incidents";

	private static final UUID SALMA = UUID.fromString("10000000-0000-4000-8000-000000000001");

	private static final UUID YOUSSEF = UUID.fromString("10000000-0000-4000-8000-000000000002");

	private static final UUID OTHER = UUID.fromString("10000000-0000-4000-8000-000000000003");

	private static final UUID KARIM = UUID.fromString("10000000-0000-4000-8000-000000000004");

	private static final UUID NADIA = UUID.fromString("10000000-0000-4000-8000-000000000005");

	private static final UUID ADMIN = UUID.fromString("10000000-0000-4000-8000-000000000006");

	private static final UUID KARIM_DRIVER = UUID.fromString("50000000-0000-4000-8000-000000000004");

	private static final UUID NADIA_DRIVER = UUID.fromString("50000000-0000-4000-8000-000000000005");

	private static final UUID BORROWING = UUID.fromString("30000000-0000-4000-8000-000000000001");

	private static final UUID OUTBOUND = UUID.fromString("40000000-0000-4000-8000-000000000001");

	private static final UUID RETURN = UUID.fromString("40000000-0000-4000-8000-000000000002");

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

	/** Youssef has a book of Salma. Karim brought it, and Nadia takes it back. */
	@BeforeEach
	void start() {
		for (String table : List.of("incidents", "pending_sync", "payments", "verification_codes", "deliveries")) {
			this.jdbc.update("delete from " + table);
		}
		SERVICES.reset();
		SERVICES.addDriver(KARIM_DRIVER, KARIM, true, true, true);
		SERVICES.addDriver(NADIA_DRIVER, NADIA, true, true, true);
		addDelivery(OUTBOUND, "OUTBOUND", SALMA, YOUSSEF, KARIM_DRIVER, "COMPLETED");
		addDelivery(RETURN, "RETURN", YOUSSEF, SALMA, NADIA_DRIVER, "ASSIGNED");
	}

	// Report

	@Test
	void memberReportsAProblemOfADelivery() throws Exception {
		report(SALMA, Map.of("description", "  La couverture est déchirée. ")).andExpect(status().isCreated())
			.andExpect(jsonPath("$.length()").value(8))
			.andExpect(jsonPath("$.id").isNotEmpty())
			.andExpect(jsonPath("$.borrowingId").value(BORROWING.toString()))
			.andExpect(jsonPath("$.deliveryId").value(OUTBOUND.toString()))
			.andExpect(jsonPath("$.category").value("BOOK_DAMAGED"))
			.andExpect(jsonPath("$.description").value("La couverture est déchirée."))
			.andExpect(jsonPath("$.status").value("OPEN"))
			.andExpect(jsonPath("$.resolution").value(nullValue()))
			.andExpect(jsonPath("$.createdAt").value(containsString("Z")));

		assertThat(this.jdbc.queryForObject("select reporter_id from incidents", UUID.class)).isEqualTo(SALMA);
		// Nothing else moves.
		assertThat(this.jdbc.queryForObject("select status from deliveries where id = ?", String.class, OUTBOUND))
			.isEqualTo("COMPLETED");
		assertThat(count("pending_sync")).isZero();
	}

	@Test
	void bothMembersReportAProblemOfTheBorrowing() throws Exception {
		for (UUID member : List.of(SALMA, YOUSSEF)) {
			report(member, borrowingOnly()).andExpect(status().isCreated())
				.andExpect(jsonPath("$.deliveryId").value(nullValue()));
		}
		assertThat(count("incidents")).isEqualTo(2);
	}

	@Test
	void driverReportsOnlyAboutTheirOwnDelivery() throws Exception {
		report(KARIM, Map.of(), "MEMBER", "DRIVER").andExpect(status().isCreated());
		report(NADIA, Map.of("deliveryId", RETURN), "MEMBER", "DRIVER").andExpect(status().isCreated());

		report(NADIA, Map.of(), "MEMBER", "DRIVER").andExpect(status().isNotFound());
		report(KARIM, borrowingOnly(), "MEMBER", "DRIVER").andExpect(status().isNotFound());
		// Not a driver any more in this token.
		report(KARIM, Map.of()).andExpect(status().isNotFound());
	}

	@Test
	void othersSeeNothing() throws Exception {
		for (Map<String, Object> target : List.of(Map.<String, Object>of(), borrowingOnly())) {
			report(OTHER, target).andExpect(status().isNotFound()).andExpect(jsonPath("$.code").value("NOT_FOUND"));
			report(OTHER, target, "MEMBER", "DRIVER").andExpect(status().isNotFound());
		}
		report(ADMIN, Map.of(), "ADMIN").andExpect(status().isForbidden());
		this.mvc.perform(get(INCIDENTS)).andExpect(status().isUnauthorized());
		assertThat(count("incidents")).isZero();
	}

	@Test
	void deliveryMustBelongToTheBorrowing() throws Exception {
		report(SALMA, Map.of("borrowingId", UUID.randomUUID())).andExpect(status().isNotFound());
		report(SALMA, Map.of("deliveryId", UUID.randomUUID())).andExpect(status().isNotFound());
	}

	@ParameterizedTest
	@ValueSource(strings = { "PENDING", "CANCELLED" })
	void reportNeedsADeliveryWithADriver(String status) throws Exception {
		this.jdbc.update("delete from deliveries where id = ?", OUTBOUND);
		this.jdbc.update("update deliveries set status = ?, driver_id = null", status);
		for (Map<String, Object> target : List.of(Map.<String, Object>of("deliveryId", RETURN), borrowingOnly())) {
			report(YOUSSEF, target).andExpect(status().isConflict())
				.andExpect(jsonPath("$.code").value("INVALID_DELIVERY_STATE"));
		}
		assertThat(count("incidents")).isZero();
	}

	@Test
	void sameOpenReportIsKeptOnce() throws Exception {
		String first = id(report(SALMA, Map.of()));
		assertThat(id(report(SALMA, Map.of()).andExpect(status().isCreated()))).isEqualTo(first);

		for (Map<String, Object> change : List.<Map<String, Object>>of(Map.of("category", "DELAY"),
				Map.of("description", "Autre chose."), Map.of("deliveryId", RETURN), borrowingOnly())) {
			assertThat(id(report(SALMA, change))).isNotEqualTo(first);
		}
		assertThat(id(report(YOUSSEF, Map.of()))).isNotEqualTo(first);

		// Once answered, the same problem can come back.
		this.jdbc.update("update incidents set status = 'RESOLVED' where id = ?", UUID.fromString(first));
		assertThat(id(report(SALMA, Map.of()))).isNotEqualTo(first);
	}

	@Test
	void invalidReportIsRefused() throws Exception {
		for (String description : List.of("", "   ", "a".repeat(1001))) {
			report(SALMA, Map.of("description", description)).andExpect(status().isBadRequest())
				.andExpect(jsonPath("$.code").value("VALIDATION_ERROR"))
				.andExpect(jsonPath("$.fieldErrors[0].field").value("description"));
		}
		call(post(INCIDENTS).contentType(MediaType.APPLICATION_JSON).content("{}"), SALMA, "MEMBER")
			.andExpect(status().isBadRequest())
			.andExpect(jsonPath("$.fieldErrors", hasSize(3)));
		report(SALMA, Map.of("category", "UNKNOWN")).andExpect(status().isBadRequest())
			.andExpect(jsonPath("$.code").value("INVALID_REQUEST"));
		report(SALMA, Map.of("description", "a".repeat(1000))).andExpect(status().isCreated());
	}

	// List

	@Test
	void everyoneReadsTheirOwnReports() throws Exception {
		report(SALMA, Map.of("description", "Premier")).andExpect(status().isCreated());
		report(SALMA, Map.of("description", "Second")).andExpect(status().isCreated());
		report(YOUSSEF, Map.of()).andExpect(status().isCreated());
		this.jdbc.update("update incidents set status = 'RESOLVED', resolution = 'Vu avec le livreur.' "
				+ "where description = 'Premier'");

		list(SALMA, "").andExpect(jsonPath("$.totalElements").value(2))
			.andExpect(jsonPath("$.content[0].description").value("Second"))
			.andExpect(jsonPath("$.content[1].status").value("RESOLVED"))
			.andExpect(jsonPath("$.content[1].resolution").value("Vu avec le livreur."));
		list(SALMA, "?page=1&size=1").andExpect(jsonPath("$.content[0].description").value("Premier"));
		list(SALMA, "?borrowingId=" + BORROWING).andExpect(jsonPath("$.totalElements").value(2));
		list(SALMA, "?borrowingId=" + UUID.randomUUID()).andExpect(jsonPath("$.totalElements").value(0));
		list(KARIM, "").andExpect(jsonPath("$.totalElements").value(0));
	}

	// Tools

	private void addDelivery(UUID id, String type, UUID sender, UUID recipient, UUID driver, String status) {
		this.jdbc.update("""
				insert into deliveries (id, borrowing_id, type, sender_id, recipient_id, payer_id, driver_id, book_title,
				sender_name, recipient_name, pickup_address, destination_address, minimum_price, proposed_price, status)
				values (?, ?, ?, ?, ?, ?, ?, 'Atomic Habits', 'Remettant', 'Destinataire', 'Fès', 'Rabat', 10, 15, ?)""",
				id, BORROWING, type, sender, recipient, YOUSSEF, driver, status);
	}

	private static Map<String, Object> borrowingOnly() {
		Map<String, Object> change = new HashMap<>();
		change.put("deliveryId", null);
		return change;
	}

	private ResultActions report(UUID user, Map<String, Object> change, String... roles) throws Exception {
		Map<String, Object> body = new HashMap<>(Map.of("borrowingId", BORROWING, "deliveryId", OUTBOUND, "category",
				"BOOK_DAMAGED", "description", "La couverture est déchirée."));
		body.putAll(change);
		return call(post(INCIDENTS).contentType(MediaType.APPLICATION_JSON).content(this.json.writeValueAsString(body)),
				user, (roles.length == 0) ? new String[] { "MEMBER" } : roles);
	}

	private ResultActions list(UUID user, String query) throws Exception {
		return call(get(INCIDENTS + query), user, "MEMBER").andExpect(status().isOk());
	}

	private String id(ResultActions answer) throws Exception {
		return this.json.readTree(answer.andReturn().getResponse().getContentAsString()).get("id").asString();
	}

	private int count(String table) {
		return this.jdbc.queryForObject("select count(*) from " + table, Integer.class);
	}

	private ResultActions call(MockHttpServletRequestBuilder request, UUID user, String... roles) throws Exception {
		return this.mvc.perform(request.header("Authorization", "Bearer " + TestTokens.create(user, roles)));
	}

}
