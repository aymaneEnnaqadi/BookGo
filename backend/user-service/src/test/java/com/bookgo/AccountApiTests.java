package com.bookgo;

import static org.assertj.core.api.Assertions.assertThat;
import static org.hamcrest.Matchers.containsString;
import static org.hamcrest.Matchers.contains;
import static org.hamcrest.Matchers.hasItem;
import static org.hamcrest.Matchers.not;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.time.Instant;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.concurrent.Callable;
import java.util.concurrent.CyclicBarrier;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

import javax.crypto.spec.SecretKeySpec;

import com.bookgo.config.FirstAdminInitializer;
import com.bookgo.service.IUserService;
import com.jayway.jsonpath.JsonPath;
import jakarta.validation.Validator;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.CsvSource;
import tools.jackson.databind.json.JsonMapper;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.context.annotation.Import;
import org.springframework.http.MediaType;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.security.oauth2.jwt.JwtClaimsSet;
import org.springframework.security.oauth2.jwt.JwtDecoder;
import org.springframework.security.oauth2.jwt.JwtEncoder;
import org.springframework.security.oauth2.jwt.JwtEncoderParameters;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.security.oauth2.jwt.NimbusJwtEncoder;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultActions;
import org.springframework.test.web.servlet.request.MockHttpServletRequestBuilder;

/** Registration, login, profile and internal endpoint, through the real security filters and database. */
@SpringBootTest
@AutoConfigureMockMvc
@Import(TestDatabase.class)
class AccountApiTests {

	private static final String EMAIL = "lecteur@example.com";

	private static final String PASSWORD = "un-mot-de-passe";

	@Autowired
	private MockMvc mvc;

	@Autowired
	private JdbcTemplate jdbc;

	@Autowired
	private JwtEncoder jwtEncoder;

	@Autowired
	private JwtDecoder jwtDecoder;

	@Autowired
	private JsonMapper json;

	@Autowired
	private IUserService userService;

	@Autowired
	private Validator validator;

	@BeforeEach
	void emptyDatabase() {
		this.jdbc.update("delete from drivers");
		this.jdbc.update("delete from user_roles");
		this.jdbc.update("delete from users");
	}

	// Registration

	@Test
	void registrationCreatesAMemberWithAHashedPassword() throws Exception {
		Map<String, String> body = Map.of("fullName", " Aymane ", "email", " Lecteur@Example.com ", "phone",
				"+212 6 00-00.00 00", "password", PASSWORD, "role", "ADMIN");

		register(body).andExpect(status().isCreated())
			.andExpect(jsonPath("$.length()").value(6))
			.andExpect(jsonPath("$.id").isNotEmpty())
			.andExpect(jsonPath("$.fullName").value("Aymane"))
			.andExpect(jsonPath("$.email").value(EMAIL))
			.andExpect(jsonPath("$.phone").value("+212600000000"))
			.andExpect(jsonPath("$.roles", contains("MEMBER")))
			.andExpect(jsonPath("$.status").value("ACTIVE"));

		String hash = this.jdbc.queryForObject("select password_hash from users", String.class);
		assertThat(hash).startsWith("$2").doesNotContain(PASSWORD);
	}

	@Test
	void emailIsUniqueWhateverItsCase() throws Exception {
		register(EMAIL).andExpect(status().isCreated());

		register("LECTEUR@example.com").andExpect(status().isConflict())
			.andExpect(jsonPath("$.code").value("EMAIL_ALREADY_EXISTS"));
	}

	@Test
	void simultaneousRegistrationsCreateOneAccount() throws Exception {
		CyclicBarrier start = new CyclicBarrier(2);
		Callable<Integer> registration = () -> {
			start.await();
			return register(EMAIL).andReturn().getResponse().getStatus();
		};
		try (ExecutorService threads = Executors.newFixedThreadPool(2)) {
			var first = threads.submit(registration);
			var second = threads.submit(registration);
			assertThat(List.of(first.get(), second.get())).containsExactlyInAnyOrder(201, 409);
		}
		assertThat(this.jdbc.queryForObject("select count(*) from users", Integer.class)).isEqualTo(1);
	}

	@ParameterizedTest
	@CsvSource({ "fullName,'  '", "email,lecteur", "email,lecteur@example", "email,", "phone,abc", "phone,", "password,court",
			"password,", "password,ééééééééééééééééééééééééééééééééééééé" })
	void invalidFieldIsNamed(String field, String value) throws Exception {
		Map<String, String> body = account(EMAIL);
		body.put(field, value);

		register(body).andExpect(status().isBadRequest())
			.andExpect(jsonPath("$.code").value("VALIDATION_ERROR"))
			.andExpect(jsonPath("$.fieldErrors.length()").value(1))
			.andExpect(jsonPath("$.fieldErrors[0].field").value(field))
			.andExpect(jsonPath("$.fieldErrors[0].message").isNotEmpty());
		assertThat(this.jdbc.queryForObject("select count(*) from users", Integer.class)).isZero();
	}

	// Login

	@Test
	void loginReturnsATokenValidForThreeHours() throws Exception {
		register(EMAIL);

		String body = login(" LECTEUR@example.com", PASSWORD).andExpect(status().isOk())
			.andExpect(jsonPath("$.tokenType").value("Bearer"))
			.andExpect(jsonPath("$.expiresInSeconds").value(10800))
			.andExpect(jsonPath("$.user.email").value(EMAIL))
			.andExpect(jsonPath("$.user.roles", contains("MEMBER")))
			.andExpect(content().string(not(containsString("assword"))))
			.andReturn()
			.getResponse()
			.getContentAsString();

		Jwt token = this.jwtDecoder.decode(JsonPath.read(body, "$.accessToken"));
		assertThat(token.getSubject()).isEqualTo(JsonPath.read(body, "$.user.id"));
		assertThat(token.getClaimAsStringList("roles")).containsExactly("MEMBER");
		assertThat(Duration.between(token.getIssuedAt(), token.getExpiresAt())).isEqualTo(Duration.ofHours(3));
	}

	@Test
	void wrongPasswordAndUnknownEmailGetTheSameAnswer() throws Exception {
		register(EMAIL);

		for (ResultActions refused : List.of(login(EMAIL, "mauvais-mot-de-passe"), login("autre@example.com", PASSWORD),
				login(EMAIL, "x".repeat(100)))) {
			refused.andExpect(status().isUnauthorized())
				.andExpect(jsonPath("$.code").value("INVALID_CREDENTIALS"))
				.andExpect(jsonPath("$.message").value("Email ou mot de passe incorrect."));
		}
	}

	@Test
	void suspendedAccountCannotLogIn() throws Exception {
		register(EMAIL);
		suspend();

		login(EMAIL, PASSWORD).andExpect(status().isForbidden())
			.andExpect(jsonPath("$.code").value("ACCOUNT_INACTIVE"));
		// Without the password, nothing says that the account exists.
		login(EMAIL, "mauvais-mot-de-passe").andExpect(status().isUnauthorized());
	}

	// Profile

	@Test
	void memberReadsAndUpdatesTheirProfile() throws Exception {
		String token = registerAndLogin(EMAIL);

		perform(get("/api/v1/users/me"), token).andExpect(status().isOk())
			.andExpect(jsonPath("$.email").value(EMAIL));
		perform(put("/api/v1/users/me"), token, profile("Nouveau nom", "nouveau@example.com"))
			.andExpect(status().isOk())
			.andExpect(jsonPath("$.fullName").value("Nouveau nom"));

		perform(get("/api/v1/users/me"), token).andExpect(jsonPath("$.email").value("nouveau@example.com"))
			.andExpect(jsonPath("$.roles", contains("MEMBER")));
		login("nouveau@example.com", PASSWORD).andExpect(status().isOk());
	}

	@Test
	void profileUpdateIsValidatedAndKeepsEmailsUnique() throws Exception {
		register("autre@example.com");
		String token = registerAndLogin(EMAIL);

		perform(put("/api/v1/users/me"), token, profile("Aymane", "autre@example.com")).andExpect(status().isConflict())
			.andExpect(jsonPath("$.code").value("EMAIL_ALREADY_EXISTS"));
		perform(put("/api/v1/users/me"), token, profile("", EMAIL)).andExpect(status().isBadRequest())
			.andExpect(jsonPath("$.fieldErrors[*].field", hasItem("fullName")));
		perform(put("/api/v1/users/me"), token, profile("Aymane", EMAIL)).andExpect(status().isOk());
	}

	@Test
	void suspendedAccountIsRefusedEvenWithAValidToken() throws Exception {
		String token = registerAndLogin(EMAIL);
		suspend();

		perform(get("/api/v1/users/me"), token).andExpect(status().isForbidden())
			.andExpect(jsonPath("$.code").value("ACCOUNT_INACTIVE"));
		perform(put("/api/v1/users/me"), token, profile("Aymane", EMAIL)).andExpect(status().isForbidden());
	}

	@Test
	void missingInvalidForgedOrExpiredTokenIsRefused() throws Exception {
		String token = registerAndLogin(EMAIL);
		JwtEncoder otherKey = NimbusJwtEncoder
			.withSecretKey(new SecretKeySpec("another-secret-with-more-than-32-chars".getBytes(StandardCharsets.UTF_8),
					"HmacSHA256"))
			.build();
		Instant now = Instant.now();

		this.mvc.perform(get("/api/v1/users/me"))
			.andExpect(status().isUnauthorized())
			.andExpect(jsonPath("$.code").value("UNAUTHENTICATED"))
			.andExpect(jsonPath("$.traceId").isNotEmpty());
		for (String refused : List.of("abc", token.substring(0, token.lastIndexOf('.') + 1),
				token(otherKey, now, "MEMBER"), token(this.jwtEncoder, now.minus(Duration.ofHours(4)), "MEMBER"),
				token(this.jwtEncoder, now, "MEMBER"))) { // The last one is valid, but its account does not exist.
			perform(get("/api/v1/users/me"), refused).andExpect(status().isUnauthorized())
				.andExpect(jsonPath("$.code").value("UNAUTHENTICATED"));
		}
	}

	@Test
	void administrationRequiresTheAdminRole() throws Exception {
		perform(get("/api/v1/admin/users"), token(this.jwtEncoder, Instant.now(), "MEMBER"))
			.andExpect(status().isForbidden())
			.andExpect(jsonPath("$.code").value("ACCESS_DENIED"));
		// The role is enough to pass the filter, but the account behind the token is read again.
		perform(get("/api/v1/admin/users"), token(this.jwtEncoder, Instant.now(), "ADMIN"))
			.andExpect(status().isUnauthorized())
			.andExpect(jsonPath("$.code").value("UNAUTHENTICATED"));
	}

	// Internal endpoint

	@Test
	void otherServicesReadAnAccountWithoutItsContacts() throws Exception {
		register(EMAIL);
		UUID id = this.jdbc.queryForObject("select id from users", UUID.class);

		internal(id).andExpect(status().isOk())
			.andExpect(jsonPath("$.length()").value(4))
			.andExpect(jsonPath("$.id").value(id.toString()))
			.andExpect(jsonPath("$.displayName").value("Aymane"))
			.andExpect(jsonPath("$.active").value(true))
			.andExpect(jsonPath("$.roles", contains("MEMBER")));
		suspend();
		internal(id).andExpect(jsonPath("$.active").value(false));
		internal(UUID.randomUUID()).andExpect(status().isNotFound()).andExpect(jsonPath("$.code").value("NOT_FOUND"));
	}

	@Test
	void internalEndpointRefusesUsers() throws Exception {
		String path = "/internal/users/" + UUID.randomUUID();

		this.mvc.perform(get(path)).andExpect(status().isUnauthorized());
		perform(get(path), token(this.jwtEncoder, Instant.now(), "ADMIN")).andExpect(status().isUnauthorized());
		this.mvc.perform(get(path).headers((headers) -> headers.setBasicAuth("test-services", "wrong")))
			.andExpect(status().isUnauthorized())
			.andExpect(jsonPath("$.code").value("UNAUTHENTICATED"));
		// The credentials of the services open nothing else.
		this.mvc
			.perform(get("/api/v1/users/me")
				.headers((headers) -> headers.setBasicAuth("test-services", "test-internal-password")))
			.andExpect(status().isUnauthorized());
	}

	// First administrator

	@Test
	void firstAdminIsCreatedOnce() throws Exception {
		startWithAdmin("admin@example.com", PASSWORD);
		startWithAdmin("second@example.com", PASSWORD);

		login("admin@example.com", PASSWORD).andExpect(jsonPath("$.user.roles", contains("ADMIN")));
		login("second@example.com", PASSWORD).andExpect(status().isUnauthorized());
	}

	@Test
	void firstAdminNeverPromotesAnExistingAccount() throws Exception {
		register(EMAIL);

		startWithAdmin(EMAIL, "mot-de-passe-admin");

		login(EMAIL, PASSWORD).andExpect(jsonPath("$.user.roles", contains("MEMBER")));
	}

	@Test
	void firstAdminNeedsAnEmailAndAValidPassword() {
		startWithAdmin("", "");
		startWithAdmin("admin@example.com", "court");

		assertThat(this.jdbc.queryForObject("select count(*) from users", Integer.class)).isZero();
	}

	// Documentation

	@Test
	void openApiDescribesTheRoutes() throws Exception {
		this.mvc.perform(get("/v3/api-docs"))
			.andExpect(status().isOk())
			.andExpect(jsonPath("$.paths['/api/v1/auth/register'].post.responses['201']").exists())
			.andExpect(jsonPath("$.paths['/api/v1/auth/login'].post.security").isEmpty())
			.andExpect(jsonPath("$.paths['/api/v1/users/me'].get.parameters").doesNotExist())
			.andExpect(jsonPath("$.security[0].token").exists());
	}

	private void startWithAdmin(String email, String password) {
		new FirstAdminInitializer(this.userService, this.validator, "Admin", email, "+212600000001", password).run(null);
	}

	private void suspend() {
		this.jdbc.update("update users set status = 'SUSPENDED'");
	}

	private static Map<String, String> account(String email) {
		Map<String, String> body = profile("Aymane", email);
		body.put("password", PASSWORD);
		return body;
	}

	private static Map<String, String> profile(String fullName, String email) {
		return new HashMap<>(Map.of("fullName", fullName, "email", email, "phone", "+212600000000"));
	}

	private ResultActions register(String email) throws Exception {
		return register(account(email));
	}

	private ResultActions register(Map<String, String> body) throws Exception {
		return this.mvc.perform(withBody(post("/api/v1/auth/register"), body));
	}

	private ResultActions login(String email, String password) throws Exception {
		return this.mvc.perform(withBody(post("/api/v1/auth/login"), Map.of("email", email, "password", password)));
	}

	private String registerAndLogin(String email) throws Exception {
		register(email);
		return JsonPath.read(login(email, PASSWORD).andReturn().getResponse().getContentAsString(), "$.accessToken");
	}

	private ResultActions internal(UUID id) throws Exception {
		return this.mvc.perform(get("/internal/users/" + id)
			.headers((headers) -> headers.setBasicAuth("test-services", "test-internal-password")));
	}

	private ResultActions perform(MockHttpServletRequestBuilder request, String token) throws Exception {
		return this.mvc.perform(request.header("Authorization", "Bearer " + token));
	}

	private ResultActions perform(MockHttpServletRequestBuilder request, String token, Map<String, String> body)
			throws Exception {
		return perform(withBody(request, body), token);
	}

	private MockHttpServletRequestBuilder withBody(MockHttpServletRequestBuilder request, Map<String, String> body) {
		return request.contentType(MediaType.APPLICATION_JSON).content(this.json.writeValueAsString(body));
	}

	private static String token(JwtEncoder encoder, Instant issuedAt, String role) {
		JwtClaimsSet claims = JwtClaimsSet.builder()
			.subject(UUID.randomUUID().toString())
			.claim("roles", List.of(role))
			.issuedAt(issuedAt)
			.expiresAt(issuedAt.plus(Duration.ofHours(3)))
			.build();
		return encoder.encode(JwtEncoderParameters.from(claims)).getTokenValue();
	}

}
