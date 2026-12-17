package com.bookgo;

import static org.assertj.core.api.Assertions.assertThat;

import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.time.Instant;
import java.util.Arrays;
import java.util.List;

import javax.crypto.spec.SecretKeySpec;

import org.junit.jupiter.api.Test;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.SpringBootTest.WebEnvironment;
import org.springframework.boot.test.web.server.LocalServerPort;
import org.springframework.context.annotation.Import;
import org.springframework.core.io.ByteArrayResource;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.security.oauth2.jwt.JwtClaimsSet;
import org.springframework.security.oauth2.jwt.JwtEncoderParameters;
import org.springframework.security.oauth2.jwt.NimbusJwtEncoder;
import org.springframework.util.LinkedMultiValueMap;
import org.springframework.web.client.RestClient;

/** Starts the whole service on a real PostgreSQL, without a config server or Eureka. */
@SpringBootTest(webEnvironment = WebEnvironment.RANDOM_PORT)
@Import(TestDatabase.class)
class BookServiceApplicationTests {

	/** The same as in src/test/resources/application.yml. */
	private static final String SECRET = "test-secret-with-more-than-32-characters";

	@LocalServerPort
	private int port;

	@Autowired
	private JdbcTemplate jdbc;

	@Test
	void usesPostgresql18() {
		assertThat(this.jdbc.queryForObject("show server_version", String.class)).startsWith("18.");
	}

	@Test
	void healthIsUp() {
		assertThat(get("/actuator/health").getBody()).contains("\"UP\"");
	}

	@Test
	void openApiIsPublished() {
		assertThat(get("/v3/api-docs").getBody()).contains("BookGo — Book Service");
	}

	@Test
	void unknownRouteUsesTheCommonErrorFormat() {
		ResponseEntity<String> response = get("/unknown", token(SECRET, Instant.now().plus(Duration.ofHours(3))));

		assertThat(response.getStatusCode().value()).isEqualTo(404);
		assertThat(response.getBody()).contains("\"code\":\"NOT_FOUND\"", "\"fieldErrors\":[]", "\"traceId\":\"");
	}

	@Test
	void missingForgedOrExpiredTokenIsRefused() {
		Instant later = Instant.now().plus(Duration.ofHours(3));
		for (String refused : Arrays.asList(null, "abc", token("another-secret-with-more-than-32-chars", later),
				token(SECRET, Instant.now().minus(Duration.ofMinutes(5))))) {
			ResponseEntity<String> response = get("/api/v1/unknown", refused);

			assertThat(response.getStatusCode().value()).isEqualTo(401);
			assertThat(response.getBody()).contains("\"code\":\"UNAUTHENTICATED\"", "\"traceId\":\"");
		}
	}

	@Test
	void memberReachesNeitherTheAdministrationNorTheInternalRoutes() {
		String member = token(SECRET, Instant.now().plus(Duration.ofHours(3)));

		ResponseEntity<String> administration = get("/api/v1/admin/unknown", member);
		assertThat(administration.getStatusCode().value()).isEqualTo(403);
		assertThat(administration.getBody()).contains("\"code\":\"ACCESS_DENIED\"");

		// A user token proves nothing there.
		ResponseEntity<String> internal = get("/internal/unknown", member);
		assertThat(internal.getStatusCode().value()).isEqualTo(401);
		assertThat(internal.getBody()).contains("\"code\":\"UNAUTHENTICATED\"");
	}

	@Test
	void photoOverFiveMegabytesIsRefusedWithAClearError() {
		for (int megabytes : List.of(6, 20)) {
			var body = new LinkedMultiValueMap<String, Object>();
			body.add("file", new ByteArrayResource(new byte[megabytes * 1024 * 1024]) {
				@Override
				public String getFilename() {
					return "photo.jpg";
				}
			});
			ResponseEntity<String> response = client().put()
				.uri("/api/v1/books/20000000-0000-4000-8000-000000000001/cover")
				.headers((headers) -> headers.setBearerAuth(token(SECRET, Instant.now().plus(Duration.ofHours(3)))))
				.contentType(MediaType.MULTIPART_FORM_DATA)
				.body(body)
				.retrieve()
				.toEntity(String.class);

			assertThat(response.getStatusCode().value()).isEqualTo(400);
			assertThat(response.getBody()).contains("\"code\":\"INVALID_COVER\"", "5 Mo maximum");
		}
	}

	private ResponseEntity<String> get(String path) {
		return get(path, null);
	}

	private ResponseEntity<String> get(String path, String token) {
		return client().get()
			.uri(path)
			.headers((headers) -> {
				if (token != null) {
					headers.setBearerAuth(token);
				}
			})
			.retrieve()
			.toEntity(String.class);
	}

	private RestClient client() {
		return RestClient.builder()
			.baseUrl("http://localhost:" + this.port)
			.defaultStatusHandler((status) -> true, (request, response) -> {
			})
			.build();
	}

	/** Signed like the tokens of user-service. */
	private static String token(String secret, Instant expiresAt) {
		JwtClaimsSet claims = JwtClaimsSet.builder()
			.subject("10000000-0000-4000-8000-000000000001")
			.claim("roles", List.of("MEMBER"))
			.issuedAt(expiresAt.minus(Duration.ofHours(3)))
			.expiresAt(expiresAt)
			.build();
		return NimbusJwtEncoder
			.withSecretKey(new SecretKeySpec(secret.getBytes(StandardCharsets.UTF_8), "HmacSHA256"))
			.build()
			.encode(JwtEncoderParameters.from(claims))
			.getTokenValue();
	}

}
