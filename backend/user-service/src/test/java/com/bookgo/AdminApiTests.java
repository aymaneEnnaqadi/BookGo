package com.bookgo;

import static org.hamcrest.Matchers.contains;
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
import java.util.function.Supplier;

import com.jayway.jsonpath.JsonPath;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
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

/** The accounts and the driver applications seen by an administrator (A01, A02). */
@SpringBootTest
@AutoConfigureMockMvc
@Import(TestDatabase.class)
class AdminApiTests {

	private static final String PASSWORD = "un-mot-de-passe";

	@Autowired
	private MockMvc mvc;

	@Autowired
	private JdbcTemplate jdbc;

	@Autowired
	private JwtEncoder jwtEncoder;

	@Autowired
	private JsonMapper json;

	private UUID admin;

	@BeforeEach
	void createAdmin() throws Exception {
		this.jdbc.update("delete from drivers");
		this.jdbc.update("delete from user_roles");
		this.jdbc.update("delete from users");
		this.admin = register("Administrateur", "admin@example.com");
		this.jdbc.update("update user_roles set role = 'ADMIN' where user_id = ?", this.admin);
	}

	// Accounts (A01)

	@Test
	void adminListsAccountsByNameWithoutPasswords() throws Exception {
		register("zineb Alaoui", "zineb@example.com");
		UUID amine = register("Amine Tazi", "amine@example.com");

		asAdmin(get("/api/v1/admin/users")).andExpect(status().isOk())
			.andExpect(jsonPath("$.totalElements").value(3))
			.andExpect(jsonPath("$.content[*].fullName", contains("Administrateur", "Amine Tazi", "zineb Alaoui")))
			.andExpect(jsonPath("$.content[0].roles", contains("ADMIN")))
			.andExpect(jsonPath("$.content[1].id").value(amine.toString()))
			.andExpect(jsonPath("$.content[1].email").value("amine@example.com"))
			.andExpect(jsonPath("$.content[1].phone").value("+212600000000"))
			.andExpect(jsonPath("$.content[1].status").value("ACTIVE"))
			.andExpect(jsonPath("$.content[1].length()").value(6));

		asAdmin(get("/api/v1/admin/users?page=1&size=2")).andExpect(jsonPath("$.page").value(1))
			.andExpect(jsonPath("$.size").value(2))
			.andExpect(jsonPath("$.content[*].fullName", contains("zineb Alaoui")));
	}

	@Test
	void adminFiltersAccountsByStatus() throws Exception {
		UUID nadia = register("Nadia", "nadia@example.com");
		register("Omar", "omar@example.com");
		changeStatus(nadia, "SUSPENDED");

		asAdmin(get("/api/v1/admin/users?status=SUSPENDED"))
			.andExpect(jsonPath("$.content[*].fullName", contains("Nadia")));
		asAdmin(get("/api/v1/admin/users?status=ACTIVE"))
			.andExpect(jsonPath("$.content[*].fullName", contains("Administrateur", "Omar")));
		asAdmin(get("/api/v1/admin/users?status=DELETED")).andExpect(status().isBadRequest())
			.andExpect(jsonPath("$.code").value("INVALID_REQUEST"));
	}

	@Test
	void suspendedMemberCannotLogInUntilReactivated() throws Exception {
		UUID nadia = register("Nadia", "nadia@example.com");

		changeStatus(nadia, "SUSPENDED").andExpect(status().isOk())
			.andExpect(jsonPath("$.id").value(nadia.toString()))
			.andExpect(jsonPath("$.status").value("SUSPENDED"));
		// Repeating the decision gives the same answer.
		changeStatus(nadia, "SUSPENDED").andExpect(status().isOk())
			.andExpect(jsonPath("$.status").value("SUSPENDED"));
		login("nadia@example.com").andExpect(status().isForbidden())
			.andExpect(jsonPath("$.code").value("ACCOUNT_INACTIVE"));
		as(nadia, "MEMBER", get("/api/v1/users/me")).andExpect(status().isForbidden())
			.andExpect(jsonPath("$.code").value("ACCOUNT_INACTIVE"));

		changeStatus(nadia, "ACTIVE").andExpect(status().isOk()).andExpect(jsonPath("$.status").value("ACTIVE"));
		login("nadia@example.com").andExpect(status().isOk());
	}

	@Test
	void administratorAccountIsNeverSuspended() throws Exception {
		UUID other = register("Second administrateur", "admin2@example.com");
		this.jdbc.update("update user_roles set role = 'ADMIN' where user_id = ?", other);

		for (UUID account : List.of(this.admin, other)) {
			changeStatus(account, "SUSPENDED").andExpect(status().isConflict())
				.andExpect(jsonPath("$.code").value("INVALID_ACCOUNT_STATE"));
		}
		login("admin@example.com").andExpect(status().isOk());
	}

	@Test
	void statusChangeIsValidated() throws Exception {
		UUID nadia = register("Nadia", "nadia@example.com");
		String path = "/api/v1/admin/users/" + nadia + "/status";

		asAdmin(patch(path), Map.of()).andExpect(status().isBadRequest())
			.andExpect(jsonPath("$.code").value("VALIDATION_ERROR"))
			.andExpect(jsonPath("$.fieldErrors[*].field", contains("status")));
		asAdmin(patch(path), Map.of("status", "DELETED")).andExpect(status().isBadRequest())
			.andExpect(jsonPath("$.code").value("INVALID_REQUEST"));
		changeStatus(UUID.randomUUID(), "SUSPENDED").andExpect(status().isNotFound())
			.andExpect(jsonPath("$.code").value("NOT_FOUND"));
	}

	// Applications (A02)

	@Test
	void adminListsApplicationsWaitingFirst() throws Exception {
		UUID approved = applicant("Karim", "karim@example.com", "CAR");
		UUID waiting = applicant("Youssef", "youssef@example.com", "MOTORCYCLE");
		UUID refused = applicant("Salma", "salma@example.com", "CAR");
		review(approved, "APPROVED", null);
		review(refused, "REJECTED", "Numéro injoignable.");

		asAdmin(get("/api/v1/admin/drivers")).andExpect(status().isOk())
			.andExpect(jsonPath("$.totalElements").value(3))
			.andExpect(jsonPath("$.content[0].id").value(waiting.toString()))
			.andExpect(jsonPath("$.content[0].fullName").value("Youssef"))
			.andExpect(jsonPath("$.content[0].email").value("youssef@example.com"))
			.andExpect(jsonPath("$.content[0].phone").value("+212600000000"))
			.andExpect(jsonPath("$.content[0].vehicleType").value("MOTORCYCLE"))
			.andExpect(jsonPath("$.content[0].applicationStatus").value("PENDING"));

		asAdmin(get("/api/v1/admin/drivers?applicationStatus=REJECTED"))
			.andExpect(jsonPath("$.content[*].id", contains(refused.toString())))
			.andExpect(jsonPath("$.content[0].rejectionReason").value("Numéro injoignable."));
		asAdmin(get("/api/v1/admin/drivers?applicationStatus=APPROVED&size=1"))
			.andExpect(jsonPath("$.content[*].id", contains(approved.toString())))
			.andExpect(jsonPath("$.totalElements").value(1));
	}

	// Access

	@Test
	void onlyAnActiveAdministratorUsesTheAdministration() throws Exception {
		UUID member = register("Nadia", "nadia@example.com");
		// A builder keeps the headers it is given, so each request is built again.
		List<Supplier<MockHttpServletRequestBuilder>> requests = List.of(() -> get("/api/v1/admin/users"),
				() -> get("/api/v1/admin/drivers"), () -> withBody(patch("/api/v1/admin/users/" + member + "/status"),
						Map.of("status", "SUSPENDED")));

		for (Supplier<MockHttpServletRequestBuilder> request : requests) {
			for (String role : List.of("MEMBER", "DRIVER")) {
				as(member, role, request.get()).andExpect(status().isForbidden())
					.andExpect(jsonPath("$.code").value("ACCESS_DENIED"));
			}
			this.mvc.perform(request.get()).andExpect(status().isUnauthorized());
		}
		this.jdbc.update("update users set status = 'SUSPENDED' where id = ?", this.admin);
		for (Supplier<MockHttpServletRequestBuilder> request : requests) {
			as(this.admin, "ADMIN", request.get()).andExpect(status().isForbidden())
				.andExpect(jsonPath("$.code").value("ACCOUNT_INACTIVE"));
		}
		login("nadia@example.com").andExpect(status().isOk());
	}

	@Test
	void openApiDescribesTheRoutes() throws Exception {
		this.mvc.perform(get("/v3/api-docs"))
			.andExpect(jsonPath("$.paths['/api/v1/admin/users'].get").exists())
			.andExpect(jsonPath("$.paths['/api/v1/admin/users/{id}/status'].patch").exists())
			.andExpect(jsonPath("$.paths['/api/v1/admin/drivers'].get").exists())
			.andExpect(jsonPath("$.components.schemas.UserStatusRequest.properties.status.enum",
					contains("ACTIVE", "SUSPENDED")));
	}

	private UUID register(String fullName, String email) throws Exception {
		Map<String, Object> body = Map.of("fullName", fullName, "email", email, "phone", "+212600000000", "password",
				PASSWORD);
		String answer = this.mvc.perform(withBody(post("/api/v1/auth/register"), body))
			.andExpect(status().isCreated())
			.andReturn()
			.getResponse()
			.getContentAsString();
		return UUID.fromString(JsonPath.read(answer, "$.id"));
	}

	/** Returns the id of the driver profile. */
	private UUID applicant(String fullName, String email, String vehicleType) throws Exception {
		UUID member = register(fullName, email);
		String answer = as(member, "MEMBER", withBody(post("/api/v1/drivers/apply"), Map.of("vehicleType", vehicleType)))
			.andExpect(status().isCreated())
			.andReturn()
			.getResponse()
			.getContentAsString();
		return UUID.fromString(JsonPath.read(answer, "$.id"));
	}

	private ResultActions login(String email) throws Exception {
		return this.mvc.perform(withBody(post("/api/v1/auth/login"), Map.of("email", email, "password", PASSWORD)));
	}

	private ResultActions changeStatus(UUID userId, String status) throws Exception {
		return asAdmin(patch("/api/v1/admin/users/" + userId + "/status"), Map.of("status", status));
	}

	private void review(UUID driverId, String decision, String reason) throws Exception {
		Map<String, Object> body = (reason == null) ? Map.of("applicationStatus", decision)
				: Map.of("applicationStatus", decision, "rejectionReason", reason);
		asAdmin(patch("/api/v1/admin/drivers/" + driverId + "/status"), body).andExpect(status().isOk());
	}

	private ResultActions asAdmin(MockHttpServletRequestBuilder request) throws Exception {
		return as(this.admin, "ADMIN", request);
	}

	private ResultActions asAdmin(MockHttpServletRequestBuilder request, Map<String, Object> body) throws Exception {
		return as(this.admin, "ADMIN", withBody(request, body));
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

	private MockHttpServletRequestBuilder withBody(MockHttpServletRequestBuilder request, Map<String, Object> body) {
		return request.contentType(MediaType.APPLICATION_JSON).content(this.json.writeValueAsString(body));
	}

}
