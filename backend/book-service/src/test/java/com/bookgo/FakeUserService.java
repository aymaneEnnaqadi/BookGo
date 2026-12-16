package com.bookgo;

import java.io.IOException;
import java.io.UncheckedIOException;
import java.net.InetAddress;
import java.net.InetSocketAddress;
import java.nio.charset.StandardCharsets;
import java.util.Base64;
import java.util.Map;
import java.util.UUID;
import java.util.concurrent.ConcurrentHashMap;

import com.sun.net.httpserver.HttpServer;

/** Answers to /internal/users/{id} like user-service, with the credentials of src/test/resources/application.yml. */
class FakeUserService {

	private static final String AUTHORIZATION = "Basic " + Base64.getEncoder()
		.encodeToString("test-services:test-internal-password".getBytes(StandardCharsets.UTF_8));

	private final Map<String, String> accounts = new ConcurrentHashMap<>();

	private final HttpServer server;

	private volatile boolean isBroken;

	private volatile int calls;

	FakeUserService() {
		try {
			this.server = HttpServer.create(new InetSocketAddress(InetAddress.getLoopbackAddress(), 0), 0);
		}
		catch (IOException ex) {
			throw new UncheckedIOException(ex);
		}
		this.server.createContext("/internal/users/", (exchange) -> {
			this.calls++;
			String path = exchange.getRequestURI().getPath();
			String account = this.accounts.get(path.substring(path.lastIndexOf('/') + 1));
			int status = this.isBroken ? 500
					: !AUTHORIZATION.equals(exchange.getRequestHeaders().getFirst("Authorization")) ? 401
							: (account == null) ? 404 : 200;
			byte[] body = ((status == 200) ? account : "{}").getBytes(StandardCharsets.UTF_8);
			exchange.getResponseHeaders().set("Content-Type", "application/json");
			exchange.sendResponseHeaders(status, body.length);
			exchange.getResponseBody().write(body);
			exchange.close();
		});
		this.server.start();
	}

	String url() {
		return "http://localhost:" + this.server.getAddress().getPort();
	}

	void reset() {
		this.accounts.clear();
		this.isBroken = false;
		this.calls = 0;
	}

	void addAccount(UUID id, String name, boolean isActive) {
		this.accounts.put(id.toString(), """
				{"id":"%s","displayName":"%s","active":%s,"roles":["MEMBER"]}""".formatted(id, name, isActive));
	}

	void breakDown() {
		this.isBroken = true;
	}

	int calls() {
		return this.calls;
	}

	void stop() {
		this.server.stop(0);
	}

}
