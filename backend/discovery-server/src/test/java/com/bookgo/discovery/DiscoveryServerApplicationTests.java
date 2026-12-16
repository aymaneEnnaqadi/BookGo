package com.bookgo.discovery;

import static org.assertj.core.api.Assertions.assertThat;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.SpringBootTest.WebEnvironment;
import org.springframework.boot.test.web.server.LocalServerPort;
import org.springframework.http.MediaType;
import org.springframework.web.client.RestClient;

@SpringBootTest(webEnvironment = WebEnvironment.RANDOM_PORT)
class DiscoveryServerApplicationTests {

	@LocalServerPort
	private int port;

	@Value("${eureka.client.register-with-eureka}")
	private boolean registersWithItself;

	@Test
	void doesNotRegisterWithItself() {
		assertThat(registersWithItself).isFalse();
	}

	@Test
	void aRegisteredServiceCanBeFound() {
		client().post()
			.uri("/eureka/apps/BOOK-SERVICE")
			.contentType(MediaType.APPLICATION_JSON)
			.body("""
					{"instance": {
					  "instanceId": "book-1", "hostName": "localhost", "app": "BOOK-SERVICE",
					  "ipAddr": "127.0.0.1", "vipAddress": "book-service", "status": "UP",
					  "port": {"$": 8082, "@enabled": "true"},
					  "dataCenterInfo": {
					    "@class": "com.netflix.appinfo.InstanceInfo$DefaultDataCenterInfo", "name": "MyOwn"}
					}}""")
			.retrieve()
			.toBodilessEntity();

		String found = client().get()
			.uri("/eureka/apps/BOOK-SERVICE")
			.accept(MediaType.APPLICATION_JSON)
			.retrieve()
			.body(String.class);

		assertThat(found).contains("book-1").contains("8082");
	}

	@Test
	void healthIsUp() {
		assertThat(client().get().uri("/actuator/health").retrieve().body(String.class)).contains("\"UP\"");
	}

	private RestClient client() {
		return RestClient.create("http://localhost:" + port);
	}

}
