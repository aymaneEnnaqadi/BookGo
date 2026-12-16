package com.bookgo.configserver;

import static org.assertj.core.api.Assertions.assertThat;

import java.util.HashMap;
import java.util.List;
import java.util.Map;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.CsvSource;
import org.junit.jupiter.params.provider.ValueSource;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.SpringBootTest.WebEnvironment;
import org.springframework.boot.test.web.server.LocalServerPort;
import org.springframework.web.client.RestClient;

/** Reads the real files of backend/config-repo, as the services will. */
@SpringBootTest(webEnvironment = WebEnvironment.RANDOM_PORT)
class ConfigServerApplicationTests {

	@LocalServerPort
	private int port;

	@ParameterizedTest
	@CsvSource({ "discovery-server,8761", "api-gateway,8080", "user-service,8081", "book-service,8082",
			"delivery-service,8083" })
	void eachServiceReceivesItsOwnAndTheSharedSettings(String service, int expectedPort) {
		Map<String, Object> settings = settingsOf(service);

		assertThat(settings).containsEntry("server.port", expectedPort);
		assertThat(settings).containsEntry("management.endpoints.web.exposure.include", "health");
		assertThat(settings).containsKey("eureka.client.service-url.defaultZone");
	}

	/** An optional secret has an empty default value, as in ${ADMIN_PASSWORD:}. Any other default is refused. */
	@ParameterizedTest
	@ValueSource(strings = { "discovery-server", "api-gateway", "user-service", "book-service", "delivery-service" })
	void secretsAreOnlyReferencesToEnvironmentVariables(String service) {
		settingsOf(service).forEach((key, value) -> {
			if (key.matches("(?i).*(password|secret|private-key|credentials).*")) {
				assertThat(value.toString()).as(key).matches("\\$\\{[A-Z0-9_]+:?}");
			}
		});
	}

	@Test
	void databasePasswordIsNotResolvedByTheServer() {
		assertThat(settingsOf("user-service")).containsEntry("spring.datasource.password", "${USERS_DB_PASSWORD}");
	}

	@Test
	void healthIsUp() {
		assertThat(get("/actuator/health")).containsEntry("status", "UP");
	}

	/** Property sources come most specific first, so the first value of a key wins. */
	@SuppressWarnings("unchecked")
	private Map<String, Object> settingsOf(String service) {
		Map<String, Object> settings = new HashMap<>();
		for (var source : (List<Map<String, Object>>) get("/" + service + "/default").get("propertySources")) {
			((Map<String, Object>) source.get("source")).forEach(settings::putIfAbsent);
		}
		return settings;
	}

	@SuppressWarnings("unchecked")
	private Map<String, Object> get(String path) {
		return RestClient.create("http://localhost:" + port).get().uri(path).retrieve().body(Map.class);
	}

}
