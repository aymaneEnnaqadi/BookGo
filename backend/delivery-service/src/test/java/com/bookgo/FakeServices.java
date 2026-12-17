package com.bookgo;

import java.io.IOException;
import java.io.UncheckedIOException;
import java.net.InetAddress;
import java.net.InetSocketAddress;
import java.nio.charset.StandardCharsets;
import java.util.Base64;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.CopyOnWriteArrayList;
import java.util.concurrent.Executors;

import com.sun.net.httpserver.HttpExchange;
import com.sun.net.httpserver.HttpServer;

/** Answers to /internal/** like user-service and book-service, with the credentials of the test application.yml. */
class FakeServices {

	private static final String AUTHORIZATION = "Basic " + Base64.getEncoder()
		.encodeToString("test-services:test-internal-password".getBytes(StandardCharsets.UTF_8));

	private final Map<String, String> answers = new ConcurrentHashMap<>();

	/** The bodies received by book-service. */
	final List<String> reservations = new CopyOnWriteArrayList<>();

	final List<String> syncs = new CopyOnWriteArrayList<>();

	private final HttpServer server;

	private volatile int reservationStatus;

	private volatile int syncStatus;

	private volatile String refusal;

	FakeServices() {
		try {
			this.server = HttpServer.create(new InetSocketAddress(InetAddress.getLoopbackAddress(), 0), 0);
		}
		catch (IOException ex) {
			throw new UncheckedIOException(ex);
		}
		this.server.setExecutor(Executors.newCachedThreadPool((task) -> {
			Thread thread = new Thread(task);
			thread.setDaemon(true);
			return thread;
		}));
		this.server.createContext("/internal/", this::answer);
		this.server.start();
		reset();
	}

	private void answer(HttpExchange exchange) throws IOException {
		String path = exchange.getRequestURI().getPath();
		String received = new String(exchange.getRequestBody().readAllBytes(), StandardCharsets.UTF_8);
		String found = this.answers.get(path.replace("/sync", "/reserve-delivery"));
		int status = (found == null) ? 404 : 200;
		if (!AUTHORIZATION.equals(exchange.getRequestHeaders().getFirst("Authorization"))) {
			status = 401;
		}
		else if (path.endsWith("/reserve-delivery")) {
			this.reservations.add(received);
			status = (found == null) ? 404 : this.reservationStatus;
		}
		else if (path.endsWith("/sync")) {
			this.syncs.add(received);
			status = this.syncStatus;
		}
		String text = (status == 200) ? found : """
				{"code":"%s","message":"Refus du service.","fieldErrors":[],"traceId":"1"}"""
			.formatted((found == null) ? "NOT_FOUND" : this.refusal);
		byte[] body = text.getBytes(StandardCharsets.UTF_8);
		exchange.getResponseHeaders().set("Content-Type", "application/json");
		exchange.sendResponseHeaders(status, (status == 204) ? -1 : body.length);
		if (status != 204) {
			exchange.getResponseBody().write(body);
		}
		exchange.close();
	}

	String url() {
		return "http://localhost:" + this.server.getAddress().getPort();
	}

	final void reset() {
		this.answers.clear();
		this.reservations.clear();
		this.syncs.clear();
		this.reservationStatus = 200;
		this.syncStatus = 204;
		this.refusal = "INVALID_BORROWING_STATE";
	}

	void addAccount(UUID id, String name, boolean isActive) {
		this.answers.put("/internal/users/" + id, """
				{"id":"%s","displayName":"%s","active":%s,"roles":["MEMBER"]}""".formatted(id, name, isActive));
	}

	void addDriver(UUID driverId, UUID userId, boolean isApproved, boolean isAvailable, boolean isActive) {
		this.answers.put("/internal/drivers/by-user/" + userId + "/eligibility", """
				{"driverId":"%s","userId":"%s","approved":%s,"available":%s,"accountActive":%s}"""
			.formatted(driverId, userId, isApproved, isAvailable, isActive));
	}

	void addBorrowing(UUID id, UUID owner, UUID borrower) {
		this.answers.put("/internal/borrowings/" + id + "/reserve-delivery", """
				{"borrowingId":"%s","status":"ACCEPTED","bookTitle":"Atomic Habits","ownerId":"%s",
				"ownerName":"Salma Bennani","ownerAddress":"12, rue Ibn Batouta, Fès","borrowerId":"%s",
				"borrowerName":"Youssef Amrani"}""".formatted(id, owner, borrower));
	}

	void answerReservationsWith(int status, String code) {
		this.reservationStatus = status;
		this.refusal = code;
	}

	void answerSyncsWith(int status) {
		this.syncStatus = status;
	}

	void stop() {
		this.server.stop(0);
	}

}
