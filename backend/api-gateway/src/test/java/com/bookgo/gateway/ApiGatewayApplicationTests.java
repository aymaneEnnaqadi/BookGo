package com.bookgo.gateway;

import static org.assertj.core.api.Assertions.assertThat;

import java.io.IOException;
import java.net.InetAddress;
import java.net.InetSocketAddress;
import java.net.ServerSocket;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpRequest.BodyPublishers;
import java.net.http.HttpResponse;
import java.net.http.HttpResponse.BodyHandlers;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.time.Duration;
import java.time.Instant;
import java.util.List;
import java.util.Queue;
import java.util.concurrent.ConcurrentLinkedQueue;
import java.util.regex.Pattern;
import java.util.stream.Stream;

import javax.crypto.spec.SecretKeySpec;

import com.sun.net.httpserver.HttpServer;
import org.junit.jupiter.api.AfterAll;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.Arguments;
import org.junit.jupiter.params.provider.MethodSource;
import org.junit.jupiter.params.provider.ValueSource;

import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.SpringBootTest.WebEnvironment;
import org.springframework.boot.test.web.server.LocalServerPort;
import org.springframework.security.oauth2.jwt.JwtClaimsSet;
import org.springframework.security.oauth2.jwt.JwtEncoderParameters;
import org.springframework.security.oauth2.jwt.NimbusJwtEncoder;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;

/** Sends real requests through the routes of config-repo/api-gateway.yml, to small servers that replace the services. */
@SpringBootTest(webEnvironment = WebEnvironment.RANDOM_PORT)
class ApiGatewayApplicationTests {

	private static final String ID = "20000000-0000-4000-8000-000000000001";

	/** The same as in src/test/resources/application.yml. */
	private static final String SECRET = "test-secret-with-more-than-32-characters";

	private static final String TOKEN = token(SECRET, Instant.now().plus(Duration.ofHours(3)), "MEMBER", "ADMIN");

	private static final Queue<String> received = new ConcurrentLinkedQueue<>();

	private static volatile String receivedAuthorization;

	private static final HttpServer users = start("user-service");

	private static final HttpServer books = start("book-service");

	private final HttpClient client = HttpClient.newHttpClient();

	@LocalServerPort
	private int port;

	@DynamicPropertySource
	static void services(DynamicPropertyRegistry registry) throws IOException {
		String property = "spring.cloud.discovery.client.simple.instances.%s[0].uri";
		registry.add(property.formatted("user-service"), () -> "http://localhost:" + users.getAddress().getPort());
		registry.add(property.formatted("book-service"), () -> "http://localhost:" + books.getAddress().getPort());
		// Registered but stopped: nothing listens on this port any more.
		try (ServerSocket socket = new ServerSocket(0, 1, InetAddress.getLoopbackAddress())) {
			int closedPort = socket.getLocalPort();
			registry.add(property.formatted("delivery-service"), () -> "http://localhost:" + closedPort);
		}
	}

	@BeforeEach
	void forgetRequests() {
		received.clear();
	}

	@AfterAll
	static void stopServices() {
		users.stop(0);
		books.stop(0);
	}

	@ParameterizedTest(name = "{1} {2} -> {0}")
	@MethodSource("publicRoutes")
	void everyRouteOfTheContractReachesItsService(String service, String method, String path) throws Exception {
		HttpResponse<String> response = send(method, path, TOKEN);

		if (service.equals("delivery-service")) {
			// The route exists, and the stopped service is reported in the common format.
			assertThat(response.statusCode()).isEqualTo(503);
			assertThat(response.body()).contains("\"code\":\"SERVICE_UNAVAILABLE\"", "\"traceId\":\"");
			assertThat(received).isEmpty();
		}
		else {
			assertThat(response.statusCode()).isEqualTo(200);
			assertThat(received).containsExactly(service + " " + method + " " + path);
		}
	}

	@ParameterizedTest
	@ValueSource(strings = { "/internal/users/" + ID, "/api/v1/internal/users/" + ID,
			"/user-service/internal/users/" + ID, "/api/v1/unknown", "/actuator/env" })
	void everythingElseIsRefusedWithoutReachingAService(String path) throws Exception {
		HttpResponse<String> response = send("GET", path, TOKEN);

		assertThat(response.statusCode()).isEqualTo(404);
		assertThat(response.headers().firstValue("Content-Type")).hasValue("application/json");
		assertThat(response.body()).contains("\"code\":\"NOT_FOUND\"", "\"message\":\"Ressource introuvable.\"",
				"\"fieldErrors\":[]", "\"traceId\":\"");
		assertThat(received).isEmpty();
	}

	@ParameterizedTest
	@ValueSource(strings = { "/api/v1/books/../../../internal/borrowings/" + ID + "/sync",
			"/api/v1/books/" + ID + "/../../../../internal/users/" + ID,
			"/api/v1/books/%2e%2e/%2e%2e/%2e%2e/internal/users/" + ID })
	void pathsThatGoBackAreRefused(String path) throws Exception {
		HttpResponse<String> response = send("GET", path, TOKEN);

		assertThat(response.statusCode()).isEqualTo(400);
		assertThat(response.body()).contains("\"code\":\"INVALID_REQUEST\"", "\"traceId\":\"");
		assertThat(received).isEmpty();
	}

	@ParameterizedTest
	@ValueSource(strings = { "/api/v1/auth/register", "/api/v1/auth/login" })
	void registrationAndLoginNeedNoToken(String path) throws Exception {
		assertThat(send("POST", path, null).statusCode()).isEqualTo(200);
	}

	@ParameterizedTest
	@MethodSource("refusedTokens")
	void otherRoutesNeedAValidToken(String token) throws Exception {
		for (String path : List.of("/api/v1/users/me", "/api/v1/books", "/internal/users/" + ID)) {
			HttpResponse<String> response = send("GET", path, token);

			assertThat(response.statusCode()).isEqualTo(401);
			assertThat(response.body()).contains("\"code\":\"UNAUTHENTICATED\"", "\"traceId\":\"");
		}
		assertThat(received).isEmpty();
	}

	static Stream<String> refusedTokens() {
		Instant later = Instant.now().plus(Duration.ofHours(3));
		return Stream.of(null, "abc", TOKEN.substring(0, TOKEN.lastIndexOf('.') + 1),
				token("another-secret-with-more-than-32-chars", later, "MEMBER"),
				token(SECRET, Instant.now().minus(Duration.ofMinutes(5)), "MEMBER"));
	}

	@Test
	void administrationRequiresTheAdminRole() throws Exception {
		String member = token(SECRET, Instant.now().plus(Duration.ofHours(3)), "MEMBER", "DRIVER");

		HttpResponse<String> response = send("GET", "/api/v1/admin/users", member);

		assertThat(response.statusCode()).isEqualTo(403);
		assertThat(response.body()).contains("\"code\":\"ACCESS_DENIED\"");
		assertThat(received).isEmpty();
	}

	@Test
	void webPageCanReadARefusal() throws Exception {
		HttpResponse<String> response = this.client.send(
				request("/api/v1/books").header("Origin", "http://localhost:5050").build(), BodyHandlers.ofString());

		assertThat(response.statusCode()).isEqualTo(401);
		assertThat(response.headers().allValues("Access-Control-Allow-Origin"))
			.containsExactly("http://localhost:5050");
	}

	@Test
	void tokenIsForwardedToTheService() throws Exception {
		send("GET", "/api/v1/users/me", TOKEN);

		assertThat(receivedAuthorization).isEqualTo("Bearer " + TOKEN);
	}

	@Test
	void knownWebPageMayCallTheApi() throws Exception {
		HttpResponse<String> response = preflight("http://localhost:5050");

		assertThat(response.statusCode()).isEqualTo(200);
		assertThat(response.headers().firstValue("Access-Control-Allow-Origin")).hasValue("http://localhost:5050");
		assertThat(received).isEmpty();
	}

	@Test
	void unknownWebPageIsRefused() throws Exception {
		HttpResponse<String> response = preflight("https://example.com");

		assertThat(response.statusCode()).isEqualTo(403);
		assertThat(response.headers().firstValue("Access-Control-Allow-Origin")).isEmpty();
		assertThat(received).isEmpty();
	}

	@Test
	void healthIsUp() throws Exception {
		assertThat(send("GET", "/actuator/health", null).body()).contains("\"UP\"");
	}

	/** Reads the tables of docs/API-CONTRACTS.md, so that a route added there must also be added to the gateway. */
	static Stream<Arguments> publicRoutes() throws IOException {
		String contract = Files.readString(Path.of("../../docs/API-CONTRACTS.md"));
		List<Arguments> routes = Stream.of("User", "Book", "Delivery").flatMap((name) -> {
			String section = contract.split("## \\d\\. " + name + " Service\n")[1].split("\n## ")[0];
			return Pattern.compile("(?m)^\\| (GET|POST|PUT|PATCH|DELETE) (/[^ ]+) \\|")
				.matcher(section)
				.results()
				.map((route) -> Arguments.of(name.toLowerCase() + "-service", route.group(1),
						"/api/v1" + route.group(2).replace("{id}", ID)));
		}).toList();
		assertThat(routes).hasSizeGreaterThanOrEqualTo(45);
		return routes.stream();
	}

	private HttpResponse<String> send(String method, String path, String token) throws Exception {
		HttpRequest.Builder request = request(path).method(method, BodyPublishers.noBody());
		if (token != null) {
			request.header("Authorization", "Bearer " + token);
		}
		return this.client.send(request.build(), BodyHandlers.ofString());
	}

	/** Signed like the tokens of user-service. */
	private static String token(String secret, Instant expiresAt, String... roles) {
		JwtClaimsSet claims = JwtClaimsSet.builder()
			.subject(ID)
			.claim("roles", List.of(roles))
			.issuedAt(expiresAt.minus(Duration.ofHours(3)))
			.expiresAt(expiresAt)
			.build();
		return NimbusJwtEncoder
			.withSecretKey(new SecretKeySpec(secret.getBytes(StandardCharsets.UTF_8), "HmacSHA256"))
			.build()
			.encode(JwtEncoderParameters.from(claims))
			.getTokenValue();
	}

	private HttpResponse<String> preflight(String origin) throws Exception {
		HttpRequest request = request("/api/v1/books").method("OPTIONS", BodyPublishers.noBody())
			.header("Origin", origin)
			.header("Access-Control-Request-Method", "POST")
			.header("Access-Control-Request-Headers", "authorization,content-type")
			.build();
		return this.client.send(request, BodyHandlers.ofString());
	}

	private HttpRequest.Builder request(String path) {
		return HttpRequest.newBuilder(URI.create("http://localhost:" + this.port + path));
	}

	private static HttpServer start(String service) {
		try {
			HttpServer server = HttpServer.create(new InetSocketAddress(InetAddress.getLoopbackAddress(), 0), 0);
			server.createContext("/", (exchange) -> {
				received.add(service + " " + exchange.getRequestMethod() + " " + exchange.getRequestURI());
				receivedAuthorization = exchange.getRequestHeaders().getFirst("Authorization");
				byte[] body = "{}".getBytes(StandardCharsets.UTF_8);
				exchange.sendResponseHeaders(200, body.length);
				exchange.getResponseBody().write(body);
				exchange.close();
			});
			server.start();
			return server;
		}
		catch (IOException ex) {
			throw new IllegalStateException(ex);
		}
	}

}
