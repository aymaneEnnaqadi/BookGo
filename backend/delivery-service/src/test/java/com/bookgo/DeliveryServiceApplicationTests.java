package com.bookgo;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.Test;
import org.testcontainers.postgresql.PostgreSQLContainer;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.SpringBootTest.WebEnvironment;
import org.springframework.boot.test.context.TestConfiguration;
import org.springframework.boot.test.web.server.LocalServerPort;
import org.springframework.boot.testcontainers.service.connection.ServiceConnection;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Import;
import org.springframework.http.ResponseEntity;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.web.client.RestClient;

/** Starts the whole service on a real PostgreSQL, without a config server or Eureka. */
@SpringBootTest(webEnvironment = WebEnvironment.RANDOM_PORT)
@Import(DeliveryServiceApplicationTests.Database.class)
class DeliveryServiceApplicationTests {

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
		assertThat(get("/v3/api-docs").getBody()).contains("BookGo — Delivery Service");
	}

	@Test
	void unknownRouteUsesTheCommonErrorFormat() {
		ResponseEntity<String> response = get("/unknown");

		assertThat(response.getStatusCode().value()).isEqualTo(404);
		assertThat(response.getBody()).contains("\"code\":\"NOT_FOUND\"", "\"fieldErrors\":[]", "\"traceId\":\"");
	}

	private ResponseEntity<String> get(String path) {
		return RestClient.builder()
			.baseUrl("http://localhost:" + this.port)
			.defaultStatusHandler((status) -> true, (request, response) -> {
			})
			.build()
			.get()
			.uri(path)
			.retrieve()
			.toEntity(String.class);
	}

	@TestConfiguration(proxyBeanMethods = false)
	static class Database {

		@Bean
		@ServiceConnection
		PostgreSQLContainer postgres() {
			return new PostgreSQLContainer("postgres:18.7");
		}

	}

}
