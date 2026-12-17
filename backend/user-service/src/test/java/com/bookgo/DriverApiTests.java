package com.bookgo;

import static org.assertj.core.api.Assertions.assertThat;
import static org.hamcrest.Matchers.contains;
import static org.hamcrest.Matchers.containsInAnyOrder;
import static org.hamcrest.Matchers.nullValue;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.time.Duration;
import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.concurrent.Callable;
import java.util.concurrent.CyclicBarrier;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

import com.jayway.jsonpath.JsonPath;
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
import org.springframework.security.oauth2.jwt.JwtClaimsSet;
import org.springframework.security.oauth2.jwt.JwtEncoder;
import org.springframework.security.oauth2.jwt.JwtEncoderParameters;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultActions;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;

/** Driver applications, decisions, availability and eligibility, through the real security filters and database. */
@SpringBootTest
@AutoConfigureMockMvc
@Import(TestDatabase.class)
class DriverApiTests {

	private static final String EMAIL = "candidat@example.com";

	private static final String PASSWORD = "un-mot-de-passe";

	@Autowired
	private MockMvc mvc;

	@Autowired
	private JdbcTemplate jdbc;

	@Autowired
	private JwtEncoder jwtEncoder;

	@Autowired
	private JsonMapper json;

	private UUID member;

	private UUID admin;

	@BeforeEach
	void createAccounts() throws Exception {
		this.jdbc.update("delete from drivers");
		this.jdbc.update("delete from user_roles");
		this.jdbc.update("delete from users");
		this.member = register(EMAIL);
		this.admin = register("admin@example.com");
		this.jdbc.update("update user_roles set role = 'ADMIN' where user_id = ?", this.admin);
	}

	// Application

	@Test
	void memberAppliesAndFollowsTheirApplication() throws Exception {
		as(this.member, "MEMBER", get("/api/v1/drivers/me")).andExpect(status().isNotFound())
			.andExpect(jsonPath("$.code").value("NOT_FOUND"));

		apply("MOTORCYCLE").andExpect(status().isCreated())
			.andExpect(jsonPath("$.length()").value(6))
			.andExpect(jsonPath("$.id").isNotEmpty())
			.andExpect(jsonPath("$.userId").value(this.member.toString()))
			.andExpect(jsonPath("$.vehicleType").value("MOTORCYCLE"))
			.andExpect(jsonPath("$.applicationStatus").value("PENDING"))
			.andExpect(jsonPath("$.available").value(false))
			.andExpect(jsonPath("$.rejectionReason").value(nullValue()));

		as(this.member, "MEMBER", get("/api/v1/drivers/me")).andExpect(status().isOk())
			.andExpect(jsonPath("$.applicationStatus").value("PENDING"));
		assertThat(roles()).containsExactly("MEMBER");
	}

	@Test
	void applicationNeedsAKnownVehicle() throws Exception {
		as(this.member, "MEMBER", post("/api/v1/drivers/apply"), Map.of()).andExpect(status().isBadRequest())
			.andExpect(jsonPath("$.code").value("VALIDATION_ERROR"))
			.andExpect(jsonPath("$.fieldErrors[*].field", contains("vehicleType")));
		apply("TRUCK").andExpect(status().isBadRequest()).andExpect(jsonPath("$.code").value("INVALID_REQUEST"));

		assertThat(count("drivers")).isZero();
	}

	@Test
	void clientCannotChooseTheDecision() throws Exception {
		as(this.member, "MEMBER", post("/api/v1/drivers/apply"), Map.of("vehicleType", "CAR", "applicationStatus",
				"APPROVED", "available", true, "userId", this.admin.toString()));

		as(this.member, "MEMBER", get("/api/v1/drivers/me")).andExpect(jsonPath("$.applicationStatus").value("PENDING"))
			.andExpect(jsonPath("$.available").value(false));
	}

	@Test
	void waitingOrApprovedMemberCannotApplyAgain() throws Exception {
		apply("CAR");
		apply("MOTORCYCLE").andExpect(status().isConflict())
			.andExpect(jsonPath("$.code").value("DRIVER_APPLICATION_EXISTS"));

		review(driverId(), "APPROVED", null);
		apply("MOTORCYCLE").andExpect(status().isConflict())
			.andExpect(jsonPath("$.code").value("DRIVER_APPLICATION_EXISTS"));

		as(this.member, "MEMBER", get("/api/v1/drivers/me")).andExpect(jsonPath("$.vehicleType").value("CAR"))
			.andExpect(jsonPath("$.applicationStatus").value("APPROVED"));
	}

	@Test
	void refusedMemberAppliesAgainWithTheSameProfile() throws Exception {
		apply("CAR");
		UUID id = driverId();
		review(id, "REJECTED", "Numéro injoignable.");

		apply("MOTORCYCLE").andExpect(status().isCreated())
			.andExpect(jsonPath("$.id").value(id.toString()))
			.andExpect(jsonPath("$.vehicleType").value("MOTORCYCLE"))
			.andExpect(jsonPath("$.applicationStatus").value("PENDING"))
			.andExpect(jsonPath("$.rejectionReason").value(nullValue()));

		assertThat(this.jdbc.queryForMap("select reviewed_by, reviewed_at from drivers").values())
			.containsOnlyNulls();
		review(id, "APPROVED", null).andExpect(status().isOk());
	}

	@Test
	void simultaneousApplicationsCreateOneProfile() throws Exception {
		assertThat(together(() -> apply("CAR"), () -> apply("CAR"))).containsExactlyInAnyOrder(201, 409);
		assertThat(count("drivers")).isEqualTo(1);
	}

	@Test
	void simultaneousNewApplicationsAfterARefusalKeepOne() throws Exception {
		apply("CAR");
		review(driverId(), "REJECTED", null);

		assertThat(together(() -> apply("CAR"), () -> apply("MOTORCYCLE"))).containsExactlyInAnyOrder(201, 409);
	}

	@Test
	void onlyAnActiveMemberApplies() throws Exception {
		as(this.admin, "ADMIN", post("/api/v1/drivers/apply"), Map.of("vehicleType", "CAR"))
			.andExpect(status().isForbidden())
			.andExpect(jsonPath("$.code").value("ACCESS_DENIED"));
		this.mvc.perform(get("/api/v1/drivers/me")).andExpect(status().isUnauthorized());

		suspend(this.member);
		apply("CAR").andExpect(status().isForbidden()).andExpect(jsonPath("$.code").value("ACCOUNT_INACTIVE"));
		as(this.member, "MEMBER", get("/api/v1/drivers/me")).andExpect(status().isForbidden());
		assertThat(count("drivers")).isZero();
	}

	// Decision

	@Test
	void approvalAddsTheDriverRoleAndKeepsMember() throws Exception {
		apply("CAR");

		review(driverId(), "APPROVED", "ignored").andExpect(status().isOk())
			.andExpect(jsonPath("$.length()").value(9))
			.andExpect(jsonPath("$.applicationStatus").value("APPROVED"))
			.andExpect(jsonPath("$.available").value(false))
			.andExpect(jsonPath("$.rejectionReason").value(nullValue()))
			.andExpect(jsonPath("$.fullName").value("Yassine"))
			.andExpect(jsonPath("$.email").value(EMAIL))
			.andExpect(jsonPath("$.phone").value("+212600000000"));

		assertThat(roles()).containsExactlyInAnyOrder("MEMBER", "DRIVER");
		assertThat(this.jdbc.queryForObject("select reviewed_by from drivers", UUID.class)).isEqualTo(this.admin);
		// The new role is in the next token.
		login().andExpect(jsonPath("$.user.roles", containsInAnyOrder("MEMBER", "DRIVER")));
	}

	@Test
	void refusalGivesTheReasonAndNoRole() throws Exception {
		apply("CAR");

		review(driverId(), "REJECTED", "  Numéro injoignable. ").andExpect(status().isOk());

		as(this.member, "MEMBER", get("/api/v1/drivers/me"))
			.andExpect(jsonPath("$.applicationStatus").value("REJECTED"))
			.andExpect(jsonPath("$.rejectionReason").value("Numéro injoignable."));
		assertThat(roles()).containsExactly("MEMBER");
	}

	@ParameterizedTest
	@ValueSource(strings = { "APPROVED", "REJECTED" })
	void decisionIsFinal(String decision) throws Exception {
		apply("CAR");
		review(driverId(), decision, null);

		for (String second : List.of("APPROVED", "REJECTED")) {
			review(driverId(), second, null).andExpect(status().isConflict())
				.andExpect(jsonPath("$.code").value("INVALID_APPLICATION_STATE"));
		}
		assertThat(this.jdbc.queryForObject("select application_status from drivers", String.class))
			.isEqualTo(decision);
	}

	@Test
	void simultaneousDecisionsKeepOne() throws Exception {
		apply("CAR");
		UUID id = driverId();

		assertThat(together(() -> review(id, "APPROVED", null), () -> review(id, "REJECTED", null)))
			.containsExactlyInAnyOrder(200, 409);

		boolean approved = "APPROVED"
			.equals(this.jdbc.queryForObject("select application_status from drivers", String.class));
		assertThat(roles().contains("DRIVER")).isEqualTo(approved);
	}

	@Test
	void approvalFailsEntirelyWhenTheRoleCannotBeAdded() throws Exception {
		apply("CAR");
		this.jdbc.execute("alter table user_roles add constraint test_no_driver check (role <> 'DRIVER')");
		try {
			review(driverId(), "APPROVED", null).andExpect(status().isInternalServerError());
		}
		finally {
			this.jdbc.execute("alter table user_roles drop constraint test_no_driver");
		}

		assertThat(this.jdbc.queryForObject("select application_status from drivers", String.class))
			.isEqualTo("PENDING");
		assertThat(roles()).containsExactly("MEMBER");
	}

	@Test
	void decisionIsValidated() throws Exception {
		apply("CAR");

		review(driverId(), "PENDING", null).andExpect(status().isBadRequest());
		as(this.admin, "ADMIN", patch("/api/v1/admin/drivers/" + driverId() + "/status"), Map.of())
			.andExpect(jsonPath("$.fieldErrors[*].field", contains("applicationStatus")));
		review(driverId(), "REJECTED", "x".repeat(501))
			.andExpect(jsonPath("$.fieldErrors[*].field", contains("rejectionReason")));
		review(UUID.randomUUID(), "APPROVED", null).andExpect(status().isNotFound())
			.andExpect(jsonPath("$.code").value("NOT_FOUND"));
	}

	@Test
	void onlyAnActiveAdministratorDecides() throws Exception {
		apply("CAR");
		String path = "/api/v1/admin/drivers/" + driverId() + "/status";
		Map<String, Object> approval = Map.of("applicationStatus", "APPROVED");

		for (String role : List.of("MEMBER", "DRIVER")) {
			as(this.member, role, patch(path), approval).andExpect(status().isForbidden())
				.andExpect(jsonPath("$.code").value("ACCESS_DENIED"));
		}
		suspend(this.admin);
		as(this.admin, "ADMIN", patch(path), approval).andExpect(status().isForbidden())
			.andExpect(jsonPath("$.code").value("ACCOUNT_INACTIVE"));
		assertThat(roles()).containsExactly("MEMBER");
	}

	// Availability

	@Test
	void approvedDriverChangesTheirAvailability() throws Exception {
		apply("CAR");
		review(driverId(), "APPROVED", null);

		setAvailable("DRIVER", true).andExpect(status().isOk()).andExpect(jsonPath("$.available").value(true));
		eligibility("/internal/drivers/" + driverId() + "/eligibility").andExpect(jsonPath("$.available").value(true));
		setAvailable("DRIVER", false).andExpect(jsonPath("$.available").value(false));

		as(this.member, "DRIVER", patch("/api/v1/drivers/availability"), Map.of()).andExpect(status().isBadRequest())
			.andExpect(jsonPath("$.fieldErrors[*].field", contains("available")));
	}

	@Test
	void othersCannotBecomeAvailable() throws Exception {
		setAvailable("MEMBER", true).andExpect(status().isForbidden())
			.andExpect(jsonPath("$.code").value("ACCESS_DENIED"));
		// The role of the token is not enough: the application is read again.
		setAvailable("DRIVER", true).andExpect(status().isForbidden())
			.andExpect(jsonPath("$.code").value("DRIVER_NOT_APPROVED"));
		apply("CAR");
		setAvailable("DRIVER", true).andExpect(jsonPath("$.code").value("DRIVER_NOT_APPROVED"));

		review(driverId(), "APPROVED", null);
		suspend(this.member);
		setAvailable("DRIVER", true).andExpect(status().isForbidden())
			.andExpect(jsonPath("$.code").value("ACCOUNT_INACTIVE"));
		assertThat(this.jdbc.queryForObject("select available from drivers", Boolean.class)).isFalse();
	}

	// Internal endpoints

	@Test
	void otherServicesReadTheEligibility() throws Exception {
		apply("CAR");
		UUID id = driverId();

		for (String path : List.of("/internal/drivers/" + id + "/eligibility",
				"/internal/drivers/by-user/" + this.member + "/eligibility")) {
			eligibility(path).andExpect(status().isOk())
				.andExpect(jsonPath("$.length()").value(5))
				.andExpect(jsonPath("$.driverId").value(id.toString()))
				.andExpect(jsonPath("$.userId").value(this.member.toString()))
				.andExpect(jsonPath("$.approved").value(false))
				.andExpect(jsonPath("$.available").value(false))
				.andExpect(jsonPath("$.accountActive").value(true));
		}

		review(id, "APPROVED", null);
		suspend(this.member);
		eligibility("/internal/drivers/by-user/" + this.member + "/eligibility")
			.andExpect(jsonPath("$.approved").value(true))
			.andExpect(jsonPath("$.accountActive").value(false));
	}

	@Test
	void eligibilityIsForKnownDriversAndServicesOnly() throws Exception {
		for (String path : List.of("/internal/drivers/" + this.member + "/eligibility",
				"/internal/drivers/by-user/" + this.member + "/eligibility")) {
			eligibility(path).andExpect(status().isNotFound()).andExpect(jsonPath("$.code").value("NOT_FOUND"));
			as(this.admin, "ADMIN", get(path)).andExpect(status().isUnauthorized());
		}
	}

	// Documentation

	@Test
	void openApiDescribesTheRoutes() throws Exception {
		this.mvc.perform(get("/v3/api-docs"))
			.andExpect(jsonPath("$.paths['/api/v1/drivers/apply'].post.responses['201']").exists())
			.andExpect(jsonPath("$.paths['/api/v1/drivers/me'].get").exists())
			.andExpect(jsonPath("$.paths['/api/v1/drivers/availability'].patch").exists())
			.andExpect(jsonPath("$.paths['/api/v1/admin/drivers/{id}/status'].patch").exists())
			.andExpect(jsonPath("$.components.schemas.ReviewApplicationRequest.properties.applicationStatus.enum",
					contains("APPROVED", "REJECTED")));
	}

	private UUID register(String email) throws Exception {
		Map<String, Object> body = Map.of("fullName", "Yassine", "email", email, "phone", "+212600000000", "password",
				PASSWORD);
		String answer = this.mvc.perform(withBody(post("/api/v1/auth/register"), body))
			.andExpect(status().isCreated())
			.andReturn()
			.getResponse()
			.getContentAsString();
		return UUID.fromString(JsonPath.read(answer, "$.id"));
	}

	private ResultActions login() throws Exception {
		return this.mvc.perform(withBody(post("/api/v1/auth/login"), Map.of("email", EMAIL, "password", PASSWORD)));
	}

	private ResultActions apply(String vehicleType) throws Exception {
		return as(this.member, "MEMBER", post("/api/v1/drivers/apply"), Map.of("vehicleType", vehicleType));
	}

	private ResultActions review(UUID driverId, String decision, String reason) throws Exception {
		Map<String, Object> body = (reason == null) ? Map.of("applicationStatus", decision)
				: Map.of("applicationStatus", decision, "rejectionReason", reason);
		return as(this.admin, "ADMIN", patch("/api/v1/admin/drivers/" + driverId + "/status"), body);
	}

	private ResultActions setAvailable(String role, boolean available) throws Exception {
		return as(this.member, role, patch("/api/v1/drivers/availability"), Map.of("available", available));
	}

	private ResultActions eligibility(String path) throws Exception {
		return this.mvc
			.perform(get(path).headers((headers) -> headers.setBasicAuth("test-services", "test-internal-password")));
	}

	/** Sends both requests at the same moment and returns their HTTP statuses. */
	private static List<Integer> together(Callable<ResultActions> first, Callable<ResultActions> second)
			throws Exception {
		CyclicBarrier start = new CyclicBarrier(2);
		try (ExecutorService threads = Executors.newFixedThreadPool(2)) {
			var answers = List.of(first, second).stream().map((request) -> threads.submit(() -> {
				start.await();
				return request.call().andReturn().getResponse().getStatus();
			})).toList();
			return List.of(answers.get(0).get(), answers.get(1).get());
		}
	}

	private UUID driverId() {
		return this.jdbc.queryForObject("select id from drivers", UUID.class);
	}

	private List<String> roles() {
		return this.jdbc.queryForList("select role from user_roles where user_id = ?", String.class, this.member);
	}

	private int count(String table) {
		return this.jdbc.queryForObject("select count(*) from " + table, Integer.class);
	}

	private void suspend(UUID userId) {
		this.jdbc.update("update users set status = 'SUSPENDED' where id = ?", userId);
	}

	private ResultActions as(UUID userId, String role, MockHttpServletRequestBuilder request) throws Exception {
		Instant now = Instant.now();
		JwtClaimsSet claims = JwtClaimsSet.builder()
			.subject(userId.toString())
			.claim("roles", List.of(role))
			.issuedAt(now)
			.expiresAt(now.plus(Duration.ofHours(3)))
			.build();
		String token = this.jwtEncoder.encode(JwtEncoderParameters.from(claims)).getTokenValue();
		return this.mvc.perform(request.header("Authorization", "Bearer " + token));
	}

	private ResultActions as(UUID userId, String role, MockHttpServletRequestBuilder request, Map<String, Object> body)
			throws Exception {
		return as(userId, role, withBody(request, body));
	}

	private MockHttpServletRequestBuilder withBody(MockHttpServletRequestBuilder request, Map<String, Object> body) {
		return request.contentType(MediaType.APPLICATION_JSON).content(this.json.writeValueAsString(body));
	}

}
