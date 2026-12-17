package com.bookgo;

import static org.assertj.core.api.Assertions.assertThat;
import static org.hamcrest.Matchers.contains;
import static org.hamcrest.Matchers.containsInAnyOrder;
import static org.hamcrest.Matchers.containsString;
import static org.hamcrest.Matchers.nullValue;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.time.Instant;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.concurrent.Callable;
import java.util.concurrent.CyclicBarrier;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;

import com.bookgo.dto.ReserveDeliveryRequest;
import com.bookgo.dto.SyncRequest;
import com.bookgo.entity.DeliveryEvent;
import com.bookgo.entity.DeliveryType;
import com.bookgo.service.IBorrowingDeliveryService;
import com.jayway.jsonpath.JsonPath;
import org.junit.jupiter.api.AfterAll;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.RepeatedTest;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.CsvSource;
import org.junit.jupiter.params.provider.ValueSource;
import tools.jackson.databind.json.JsonMapper;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.context.annotation.Import;
import org.springframework.http.MediaType;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultActions;
import org.springframework.test.web.servlet.request.AbstractMockHttpServletRequestBuilder;

/** Borrowings, through the real security filters, database and calls to a small server in place of user-service. */
@SpringBootTest
@AutoConfigureMockMvc
@Import(TestDatabase.class)
class BorrowingApiTests {

	private static final String BORROWINGS = "/api/v1/borrowings";

	/** Owns the books. */
	private static final UUID SALMA = UUID.fromString("10000000-0000-4000-8000-000000000001");

	private static final UUID YOUSSEF = UUID.fromString("10000000-0000-4000-8000-000000000002");

	private static final UUID NADIA = UUID.fromString("10000000-0000-4000-8000-000000000003");

	private static final UUID ADMIN = UUID.fromString("10000000-0000-4000-8000-000000000009");

	private static final String ADDRESS = "12, rue Ibn Batouta, Fès";

	private static final FakeUserService users = new FakeUserService();

	@Autowired
	private MockMvc mvc;

	@Autowired
	private JdbcTemplate jdbc;

	@Autowired
	private JsonMapper json;

	@Autowired
	private IBorrowingDeliveryService deliveries;

	@DynamicPropertySource
	static void userService(DynamicPropertyRegistry registry) {
		registry.add("spring.cloud.discovery.client.simple.instances.user-service[0].uri", users::url);
	}

	@AfterAll
	static void stopUserService() {
		users.stop();
	}

	@BeforeEach
	void startEmpty() {
		this.jdbc.update("delete from borrowings");
		this.jdbc.update("delete from books");
		users.reset();
		users.addAccount(SALMA, "Salma Bennani", true);
		users.addAccount(YOUSSEF, "Youssef Amrani", true);
		users.addAccount(NADIA, "Nadia El Fassi", true);
		users.addAccount(ADMIN, "Administrateur", true);
	}

	// Request

	@Test
	void memberAsksForABook() throws Exception {
		String book = publish("Atomic Habits");

		request(YOUSSEF, book).andExpect(status().isCreated())
			.andExpect(jsonPath("$.length()").value(17))
			.andExpect(jsonPath("$.id").isNotEmpty())
			.andExpect(jsonPath("$.bookId").value(book))
			.andExpect(jsonPath("$.bookTitle").value("Atomic Habits"))
			.andExpect(jsonPath("$.bookAuthor").value("James Clear"))
			.andExpect(jsonPath("$.bookCoverUrl").value(nullValue()))
			.andExpect(jsonPath("$.bookStatus").value("AVAILABLE"))
			.andExpect(jsonPath("$.ownerId").value(SALMA.toString()))
			.andExpect(jsonPath("$.ownerName").value("Salma Bennani"))
			.andExpect(jsonPath("$.borrowerId").value(YOUSSEF.toString()))
			.andExpect(jsonPath("$.borrowerName").value("Youssef Amrani"))
			.andExpect(jsonPath("$.status").value("PENDING"))
			.andExpect(jsonPath("$.createdAt").value(containsString("Z")))
			.andExpect(jsonPath("$.acceptedAt").value(nullValue()))
			.andExpect(jsonPath("$.outboundDeliveryId").value(nullValue()));
		assertThat(bookStatus(book)).isEqualTo("AVAILABLE");
	}

	@Test
	void sameRequestIsNotCreatedTwice() throws Exception {
		String book = publish("Atomic Habits");
		String first = id(request(YOUSSEF, book));

		assertThat(id(request(YOUSSEF, book).andExpect(status().isCreated()))).isEqualTo(first);
		assertThat(id(request(NADIA, book))).isNotEqualTo(first);

		// After an answer, the member can ask again.
		reject(SALMA, first).andExpect(status().isOk());
		assertThat(id(request(YOUSSEF, book))).isNotEqualTo(first);
	}

	@Test
	void ownBookCannotBeBorrowed() throws Exception {
		request(SALMA, publish("Atomic Habits")).andExpect(status().isBadRequest())
			.andExpect(jsonPath("$.code").value("OWN_BOOK_BORROWING"));
		assertThat(count()).isZero();
	}

	@ParameterizedTest
	@CsvSource({ "RESERVED,409,BOOK_UNAVAILABLE", "BORROWED,409,BOOK_UNAVAILABLE", "UNAVAILABLE,404,NOT_FOUND" })
	void onlyAnAvailableBookCanBeRequested(String bookStatus, int status, String code) throws Exception {
		String book = publish("Atomic Habits");
		this.jdbc.update("update books set status = ?", bookStatus);

		request(YOUSSEF, book).andExpect(status().is(status)).andExpect(jsonPath("$.code").value(code));
		assertThat(count()).isZero();
	}

	@Test
	void requestNeedsAnExistingBook() throws Exception {
		request(YOUSSEF, UUID.randomUUID().toString()).andExpect(status().isNotFound());
		perform(withBody(post(BORROWINGS), Map.of()), YOUSSEF).andExpect(status().isBadRequest())
			.andExpect(jsonPath("$.code").value("VALIDATION_ERROR"))
			.andExpect(jsonPath("$.fieldErrors[0].field").value("bookId"));
	}

	// Answer of the owner

	@Test
	void acceptingReservesTheBook() throws Exception {
		String book = publish("Atomic Habits");
		String borrowing = id(request(YOUSSEF, book));

		accept(SALMA, borrowing).andExpect(status().isOk())
			.andExpect(jsonPath("$.status").value("ACCEPTED"))
			.andExpect(jsonPath("$.bookStatus").value("RESERVED"))
			.andExpect(jsonPath("$.acceptedAt").isNotEmpty());

		assertThat(bookStatus(book)).isEqualTo("RESERVED");
		perform(get("/api/v1/books"), NADIA).andExpect(jsonPath("$.totalElements").value(0));
		assertThat(this.jdbc.queryForObject("select owner_pickup_address from borrowings", String.class))
			.isEqualTo(ADDRESS);
	}

	@Test
	void addressOfTheOwnerIsNeverShown() throws Exception {
		String borrowing = id(request(YOUSSEF, publish("Atomic Habits")));
		List<ResultActions> answers = new ArrayList<>(List.of(accept(SALMA, borrowing)));
		for (UUID member : List.of(SALMA, YOUSSEF)) {
			answers.add(perform(get(BORROWINGS), member));
			answers.add(perform(get(BORROWINGS + "/" + borrowing), member));
		}
		answers.add(cancel(YOUSSEF, borrowing));

		for (ResultActions answer : answers) {
			assertThat(text(answer.andExpect(status().isOk()))).doesNotContain("Batouta", "ddress");
		}
	}

	@ParameterizedTest
	@ValueSource(strings = { "", "   " })
	void acceptingNeedsAnAddress(String address) throws Exception {
		String book = publish("Atomic Habits");
		String borrowing = id(request(YOUSSEF, book));

		for (String refused : List.of(address, "é".repeat(301))) {
			accept(SALMA, borrowing, refused).andExpect(status().isBadRequest())
				.andExpect(jsonPath("$.code").value("VALIDATION_ERROR"))
				.andExpect(jsonPath("$.fieldErrors[0].field").value("ownerPickupAddress"));
		}
		assertThat(bookStatus(book)).isEqualTo("AVAILABLE");
		accept(SALMA, borrowing, " " + "é".repeat(300) + " ").andExpect(status().isOk());
	}

	@Test
	void otherRequestsWaitUntilTheBookIsAvailableAgain() throws Exception {
		String book = publish("Atomic Habits");
		String first = id(request(YOUSSEF, book));
		String second = id(request(NADIA, book));
		accept(SALMA, first).andExpect(status().isOk());

		accept(SALMA, second).andExpect(status().isConflict()).andExpect(jsonPath("$.code").value("BOOK_UNAVAILABLE"));
		perform(get(BORROWINGS + "/" + second), NADIA).andExpect(jsonPath("$.status").value("PENDING"))
			.andExpect(jsonPath("$.bookStatus").value("RESERVED"));
		// The same request is found again, even while the book is reserved.
		assertThat(id(request(NADIA, book))).isEqualTo(second);

		cancel(YOUSSEF, first).andExpect(status().isOk());
		accept(SALMA, second).andExpect(status().isOk());
		assertThat(bookStatus(book)).isEqualTo("RESERVED");
	}

	@Test
	void ownerRefusesARequest() throws Exception {
		String book = publish("Atomic Habits");
		String borrowing = id(request(YOUSSEF, book));

		reject(SALMA, borrowing).andExpect(status().isOk()).andExpect(jsonPath("$.status").value("REJECTED"));
		assertThat(bookStatus(book)).isEqualTo("AVAILABLE");
	}

	// Cancellation

	@Test
	void borrowerCancelsTheirRequestAndTheOwnerCannot() throws Exception {
		String borrowing = id(request(YOUSSEF, publish("Atomic Habits")));

		cancel(SALMA, borrowing).andExpect(status().isForbidden()).andExpect(jsonPath("$.code").value("ACCESS_DENIED"));
		cancel(YOUSSEF, borrowing).andExpect(status().isOk()).andExpect(jsonPath("$.status").value("CANCELLED"));
	}

	@ParameterizedTest
	@ValueSource(strings = { "10000000-0000-4000-8000-000000000001", "10000000-0000-4000-8000-000000000002" })
	void bothMembersCanCancelAnAcceptedBorrowing(UUID member) throws Exception {
		String book = publish("Atomic Habits");
		String borrowing = id(request(YOUSSEF, book));
		accept(SALMA, borrowing);

		cancel(member, borrowing).andExpect(status().isOk())
			.andExpect(jsonPath("$.status").value("CANCELLED"))
			.andExpect(jsonPath("$.bookStatus").value("AVAILABLE"));
		assertThat(bookStatus(book)).isEqualTo("AVAILABLE");
	}

	@Test
	void borrowingWithADeliveryCannotBeCancelled() throws Exception {
		String book = publish("Atomic Habits");
		String borrowing = id(request(YOUSSEF, book));
		accept(SALMA, borrowing);
		this.jdbc.update("update borrowings set outbound_delivery_id = ?", UUID.randomUUID());

		cancel(YOUSSEF, borrowing).andExpect(status().isConflict())
			.andExpect(jsonPath("$.code").value("INVALID_BORROWING_STATE"));
		assertThat(bookStatus(book)).isEqualTo("RESERVED");
	}

	@Test
	void cancellingTheDeliveryThenTheBorrowingReleasesTheBook() throws Exception {
		String book = publish("Atomic Habits");
		String borrowing = id(request(YOUSSEF, book));
		accept(SALMA, borrowing).andExpect(status().isOk());
		UUID delivery = organize(borrowing, DeliveryType.OUTBOUND);
		cancel(YOUSSEF, borrowing).andExpect(status().isConflict());

		tell(borrowing, delivery, DeliveryType.OUTBOUND, DeliveryEvent.DELIVERY_CANCELLED);
		assertThat(bookStatus(book)).isEqualTo("RESERVED");
		cancel(YOUSSEF, borrowing).andExpect(status().isOk()).andExpect(jsonPath("$.status").value("CANCELLED"));
		assertThat(bookStatus(book)).isEqualTo("AVAILABLE");
	}

	@Test
	void returnedBookCanBeBorrowedAgain() throws Exception {
		String book = publish("Atomic Habits");
		String first = id(request(YOUSSEF, book));
		String waiting = id(request(NADIA, book));
		accept(SALMA, first).andExpect(status().isOk());
		lendAndGiveBack(first);
		assertThat(bookStatus(book)).isEqualTo("AVAILABLE");

		// The member who waited, then the one who has just given it back.
		accept(SALMA, waiting).andExpect(status().isOk());
		lendAndGiveBack(waiting);
		String again = id(request(YOUSSEF, book));
		assertThat(again).isNotEqualTo(first);
		accept(SALMA, again).andExpect(status().isOk()).andExpect(jsonPath("$.bookStatus").value("RESERVED"));
		assertThat(count("COMPLETED")).isEqualTo(2);
	}

	@Test
	void withdrawingABookRefusesItsWaitingRequests() throws Exception {
		String book = publish("Atomic Habits");
		String other = id(request(YOUSSEF, publish("Le Passé simple")));
		String waiting = id(request(YOUSSEF, book));
		String cancelled = id(request(NADIA, book));
		cancel(NADIA, cancelled);

		perform(delete("/api/v1/books/" + book), SALMA).andExpect(status().isNoContent());

		perform(get(BORROWINGS + "/" + waiting), YOUSSEF).andExpect(jsonPath("$.status").value("REJECTED"))
			.andExpect(jsonPath("$.bookTitle").value("Atomic Habits"))
			.andExpect(jsonPath("$.bookStatus").value("UNAVAILABLE"));
		perform(get(BORROWINGS + "/" + cancelled), NADIA).andExpect(jsonPath("$.status").value("CANCELLED"));
		perform(get(BORROWINGS + "/" + other), YOUSSEF).andExpect(jsonPath("$.status").value("PENDING"));
	}

	// States and rights

	@ParameterizedTest
	@ValueSource(strings = { "ACCEPTED", "REJECTED", "BORROWED", "RETURNING", "COMPLETED", "CANCELLED" })
	void answeredRequestCannotBeAnsweredAgain(String state) throws Exception {
		String borrowing = id(request(YOUSSEF, publish("Atomic Habits")));
		this.jdbc.update("update borrowings set status = ?", state);

		List<ResultActions> refusals = new ArrayList<>(List.of(accept(SALMA, borrowing), reject(SALMA, borrowing)));
		if (!state.equals("ACCEPTED")) {
			refusals.addAll(List.of(cancel(SALMA, borrowing), cancel(YOUSSEF, borrowing)));
		}

		for (ResultActions refused : refusals) {
			refused.andExpect(status().isConflict()).andExpect(jsonPath("$.code").value("INVALID_BORROWING_STATE"));
		}
		assertThat(this.jdbc.queryForObject("select status from borrowings", String.class)).isEqualTo(state);
	}

	@Test
	void borrowerCannotAnswerAndOthersSeeNothing() throws Exception {
		String borrowing = id(request(YOUSSEF, publish("Atomic Habits")));

		for (ResultActions refused : List.of(accept(YOUSSEF, borrowing), reject(YOUSSEF, borrowing))) {
			refused.andExpect(status().isForbidden()).andExpect(jsonPath("$.code").value("ACCESS_DENIED"));
		}
		for (String id : List.of(borrowing, UUID.randomUUID().toString())) {
			for (ResultActions hidden : List.of(perform(get(BORROWINGS + "/" + id), NADIA), accept(NADIA, id),
					reject(NADIA, id), cancel(NADIA, id))) {
				hidden.andExpect(status().isNotFound()).andExpect(jsonPath("$.code").value("NOT_FOUND"));
			}
		}
		perform(get(BORROWINGS), NADIA).andExpect(jsonPath("$.totalElements").value(0));
		perform(get(BORROWINGS + "/" + borrowing), SALMA).andExpect(jsonPath("$.status").value("PENDING"));
	}

	@Test
	void changesNeedAnActiveAccountAndUserService() throws Exception {
		String book = publish("Atomic Habits");
		String borrowing = id(request(YOUSSEF, book));
		users.addAccount(SALMA, "Salma Bennani", false);
		users.addAccount(YOUSSEF, "Youssef Amrani", false);

		for (ResultActions refused : allChanges(book, borrowing)) {
			refused.andExpect(status().isForbidden()).andExpect(jsonPath("$.code").value("ACCOUNT_INACTIVE"));
		}
		users.breakDown();
		for (ResultActions refused : allChanges(book, borrowing)) {
			refused.andExpect(status().isServiceUnavailable())
				.andExpect(jsonPath("$.code").value("SERVICE_UNAVAILABLE"));
		}
		perform(get(BORROWINGS + "/" + borrowing), YOUSSEF).andExpect(status().isOk())
			.andExpect(jsonPath("$.status").value("PENDING"));
		perform(get(BORROWINGS), SALMA).andExpect(jsonPath("$.totalElements").value(1));
	}

	// Lists

	@Test
	void listsFollowTheScopeAndTheFilters() throws Exception {
		String habits = publish("Atomic Habits");
		String simple = publish("Le Passé simple");
		String mine = publish(YOUSSEF, "La Boîte à merveilles");
		id(request(YOUSSEF, habits));
		id(request(YOUSSEF, simple));
		id(request(NADIA, mine));
		reject(SALMA, id(request(NADIA, habits)));

		titles(YOUSSEF, "").andExpect(jsonPath("$.content[*].bookTitle",
				contains("La Boîte à merveilles", "Le Passé simple", "Atomic Habits")));
		titles(YOUSSEF, "?scope=outgoing")
			.andExpect(jsonPath("$.content[*].bookTitle", contains("Le Passé simple", "Atomic Habits")));
		titles(YOUSSEF, "?scope=incoming")
			.andExpect(jsonPath("$.content[*].bookTitle", contains("La Boîte à merveilles")));
		titles(YOUSSEF, "?scope=outgoing&bookId=" + habits)
			.andExpect(jsonPath("$.content[*].bookTitle", contains("Atomic Habits")));
		titles(SALMA, "?status=REJECTED&status=CANCELLED")
			.andExpect(jsonPath("$.content[*].borrowerName", contains("Nadia El Fassi")));
		titles(SALMA, "?status=PENDING&bookId=" + habits)
			.andExpect(jsonPath("$.content[*].borrowerName", contains("Youssef Amrani")));
		titles(SALMA, "?status=BORROWED").andExpect(jsonPath("$.totalElements").value(0));
	}

	@Test
	void ownerSeesFirstTheRequestsToAnswer() throws Exception {
		String oldest = publish("Ancienne demande");
		String accepted = publish("Acceptée");
		id(request(YOUSSEF, oldest));
		String borrowing = id(request(YOUSSEF, accepted));
		accept(SALMA, borrowing);

		titles(SALMA, "?scope=incoming")
			.andExpect(jsonPath("$.content[*].bookTitle", contains("Ancienne demande", "Acceptée")));
		titles(YOUSSEF, "?scope=outgoing")
			.andExpect(jsonPath("$.content[*].bookTitle", contains("Acceptée", "Ancienne demande")));
	}

	@Test
	void listsArePaged() throws Exception {
		for (int i = 1; i <= 5; i++) {
			request(YOUSSEF, publish("Livre " + i));
		}

		titles(YOUSSEF, "?size=2&page=1").andExpect(jsonPath("$.content[*].bookTitle", contains("Livre 3", "Livre 2")))
			.andExpect(jsonPath("$.page").value(1))
			.andExpect(jsonPath("$.size").value(2))
			.andExpect(jsonPath("$.totalElements").value(5));
		for (String invalid : List.of("size=101", "page=-1", "scope=everything", "status=LOST", "bookId=1")) {
			perform(get(BORROWINGS + "?" + invalid), YOUSSEF).andExpect(status().isBadRequest())
				.andExpect(jsonPath("$.code").value("INVALID_REQUEST"));
		}
	}

	// Administration (A03)

	@Test
	void adminSeesEveryBorrowingNewestFirst() throws Exception {
		String habits = publish("Atomic Habits");
		String mine = publish(YOUSSEF, "La Boîte à merveilles");
		String first = id(request(YOUSSEF, habits));
		id(request(NADIA, mine));
		String refused = id(request(NADIA, habits));
		accept(SALMA, first);
		reject(SALMA, refused);

		asAdmin("").andExpect(status().isOk())
			.andExpect(jsonPath("$.totalElements").value(3))
			.andExpect(jsonPath("$.content[*].bookTitle",
					contains("Atomic Habits", "La Boîte à merveilles", "Atomic Habits")))
			.andExpect(jsonPath("$.content[*].status", contains("REJECTED", "PENDING", "ACCEPTED")))
			// The same fields as for a member: the owner's address is never sent.
			.andExpect(jsonPath("$.content[2].length()").value(17))
			.andExpect(jsonPath("$.content[2].ownerName").value("Salma Bennani"))
			.andExpect(jsonPath("$.content[2].borrowerName").value("Youssef Amrani"));
		asAdmin("?status=ACCEPTED&status=PENDING")
			.andExpect(jsonPath("$.content[*].status", contains("PENDING", "ACCEPTED")));
		asAdmin("?size=1&page=2").andExpect(jsonPath("$.content[*].id", contains(first)))
			.andExpect(jsonPath("$.totalElements").value(3));
		for (String invalid : List.of("size=101", "page=-1", "status=LOST")) {
			asAdmin("?" + invalid).andExpect(status().isBadRequest())
				.andExpect(jsonPath("$.code").value("INVALID_REQUEST"));
		}
	}

	@Test
	void onlyAnActiveAdministratorSupervises() throws Exception {
		this.mvc.perform(get("/api/v1/admin/borrowings")).andExpect(status().isUnauthorized());
		perform(get("/api/v1/admin/borrowings"), SALMA).andExpect(status().isForbidden())
			.andExpect(jsonPath("$.code").value("ACCESS_DENIED"));
		users.addAccount(ADMIN, "Administrateur", false);
		asAdmin("").andExpect(status().isForbidden()).andExpect(jsonPath("$.code").value("ACCOUNT_INACTIVE"));
		users.breakDown();
		asAdmin("").andExpect(status().isServiceUnavailable())
			.andExpect(jsonPath("$.code").value("SERVICE_UNAVAILABLE"));
	}

	// Same time

	@RepeatedTest(5)
	void twoAcceptancesAtTheSameTimeGiveOneBorrowing() throws Exception {
		String book = publish("Atomic Habits");
		String first = id(request(YOUSSEF, book));
		String second = id(request(NADIA, book));

		assertThat(together(() -> accept(SALMA, first), () -> accept(SALMA, second))).containsExactlyInAnyOrder(200,
				409);
		assertThat(count("ACCEPTED")).isEqualTo(1);
		assertThat(count("PENDING")).isEqualTo(1);
		assertThat(bookStatus(book)).isEqualTo("RESERVED");
	}

	@RepeatedTest(5)
	void sameRequestSentTwiceAtTheSameTimeGivesOne() throws Exception {
		String book = publish("Atomic Habits");

		assertThat(together(() -> request(YOUSSEF, book), () -> request(YOUSSEF, book))).containsExactly(201, 201);
		assertThat(count()).isEqualTo(1);
	}

	@RepeatedTest(5)
	void bookIsEitherAcceptedOrWithdrawn() throws Exception {
		String book = publish("Atomic Habits");
		String borrowing = id(request(YOUSSEF, book));

		List<Integer> results = together(() -> accept(SALMA, borrowing),
				() -> perform(delete("/api/v1/books/" + book), SALMA));

		if (results.getFirst() == 200) {
			assertThat(results).containsExactly(200, 409);
			assertThat(bookStatus(book)).isEqualTo("RESERVED");
			assertThat(count("ACCEPTED")).isEqualTo(1);
		}
		else {
			assertThat(results).containsExactly(409, 204);
			assertThat(bookStatus(book)).isEqualTo("UNAVAILABLE");
			assertThat(count("REJECTED")).isEqualTo(1);
		}
	}

	@RepeatedTest(5)
	void acceptanceAndCancellationNeverLeaveTheBookReservedForNobody() throws Exception {
		String book = publish("Atomic Habits");
		String borrowing = id(request(YOUSSEF, book));

		List<Integer> results = together(() -> accept(SALMA, borrowing), () -> cancel(YOUSSEF, borrowing));

		assertThat(results.getLast()).isEqualTo(200);
		assertThat(count("CANCELLED")).isEqualTo(1);
		assertThat(bookStatus(book)).isEqualTo("AVAILABLE");
	}

	// Access and documentation

	@Test
	void borrowingsAreForMembers() throws Exception {
		this.mvc.perform(get(BORROWINGS)).andExpect(status().isUnauthorized());
		this.mvc.perform(get(BORROWINGS).header("Authorization", "Bearer " + TestTokens.create(SALMA, "ADMIN")))
			.andExpect(status().isForbidden());
	}

	@Test
	void openApiDescribesTheRoutes() throws Exception {
		this.mvc.perform(get("/v3/api-docs"))
			.andExpect(jsonPath("$.paths['/api/v1/borrowings'].post.responses['201']").exists())
			.andExpect(jsonPath("$.paths['/api/v1/borrowings'].get.parameters[*].name",
					containsInAnyOrder("scope", "status", "bookId", "page", "size")))
			.andExpect(jsonPath("$.paths['/api/v1/borrowings/{id}'].get").exists())
			.andExpect(jsonPath("$.paths['/api/v1/borrowings/{id}/accept'].patch.requestBody").exists())
			.andExpect(jsonPath("$.paths['/api/v1/borrowings/{id}/reject'].patch").exists())
			.andExpect(jsonPath("$.paths['/api/v1/borrowings/{id}/cancel'].patch").exists())
			.andExpect(jsonPath("$.paths['/api/v1/admin/borrowings'].get.parameters[*].name",
					containsInAnyOrder("status", "page", "size")));
	}

	private List<ResultActions> allChanges(String book, String borrowing) throws Exception {
		return List.of(request(YOUSSEF, book), accept(SALMA, borrowing), reject(SALMA, borrowing),
				cancel(YOUSSEF, borrowing));
	}

	/** Starts both calls at the same moment and returns their HTTP statuses, in order. */
	private static List<Integer> together(Callable<ResultActions> first, Callable<ResultActions> second)
			throws Exception {
		CyclicBarrier start = new CyclicBarrier(2);
		try (ExecutorService threads = Executors.newFixedThreadPool(2)) {
			List<Future<Integer>> results = new ArrayList<>();
			for (Callable<ResultActions> call : List.of(first, second)) {
				results.add(threads.submit(() -> {
					start.await();
					return call.call().andReturn().getResponse().getStatus();
				}));
			}
			return List.of(results.getFirst().get(), results.getLast().get());
		}
	}

	private String publish(String title) throws Exception {
		return publish(SALMA, title);
	}

	private String publish(UUID owner, String title) throws Exception {
		return id(perform(withBody(post("/api/v1/books"), Map.of("title", title, "author", "James Clear", "category",
				"NOVEL", "description", "Quelques pages cornées.", "condition", "GOOD")), owner));
	}

	private ResultActions request(UUID member, String book) throws Exception {
		return perform(withBody(post(BORROWINGS), Map.of("bookId", book)), member);
	}

	private ResultActions accept(UUID member, String borrowing) throws Exception {
		return accept(member, borrowing, ADDRESS);
	}

	private ResultActions accept(UUID member, String borrowing, String address) throws Exception {
		return perform(
				withBody(patch(BORROWINGS + "/" + borrowing + "/accept"), Map.of("ownerPickupAddress", address)),
				member);
	}

	private ResultActions reject(UUID member, String borrowing) throws Exception {
		return perform(patch(BORROWINGS + "/" + borrowing + "/reject"), member);
	}

	private ResultActions cancel(UUID member, String borrowing) throws Exception {
		return perform(patch(BORROWINGS + "/" + borrowing + "/cancel"), member);
	}

	/** From the acceptance to the end, as delivery-service tells it. */
	private void lendAndGiveBack(String borrowing) throws Exception {
		UUID outbound = organize(borrowing, DeliveryType.OUTBOUND);
		tell(borrowing, outbound, DeliveryType.OUTBOUND, DeliveryEvent.OUTBOUND_RECEIVED);
		UUID back = organize(borrowing, DeliveryType.RETURN);
		tell(borrowing, back, DeliveryType.RETURN, DeliveryEvent.RETURN_RECEIVED);
	}

	/** What delivery-service does when the borrower confirms a delivery. */
	private UUID organize(String borrowing, DeliveryType type) {
		UUID delivery = UUID.randomUUID();
		UUID borrower = this.jdbc.queryForObject("select borrower_id from borrowings where id = ?", UUID.class,
				UUID.fromString(borrowing));
		this.deliveries.reserve(UUID.fromString(borrowing), new ReserveDeliveryRequest(delivery, type, borrower));
		tell(borrowing, delivery, type, DeliveryEvent.DELIVERY_CREATED);
		return delivery;
	}

	private void tell(String borrowing, UUID delivery, DeliveryType type, DeliveryEvent event) {
		this.deliveries.apply(UUID.fromString(borrowing),
				new SyncRequest(UUID.randomUUID(), delivery, type, event, Instant.now()));
	}

	private ResultActions titles(UUID member, String query) throws Exception {
		return perform(get(BORROWINGS + query), member).andExpect(status().isOk());
	}

	private static String text(ResultActions result) throws Exception {
		return result.andReturn().getResponse().getContentAsString();
	}

	private static String id(ResultActions result) throws Exception {
		return JsonPath.read(text(result.andExpect(status().is2xxSuccessful())), "$.id");
	}

	private String bookStatus(String book) {
		return this.jdbc.queryForObject("select status from books where id = ?", String.class, UUID.fromString(book));
	}

	private int count() {
		return this.jdbc.queryForObject("select count(*) from borrowings", Integer.class);
	}

	private int count(String state) {
		return this.jdbc.queryForObject("select count(*) from borrowings where status = ?", Integer.class, state);
	}

	private ResultActions perform(AbstractMockHttpServletRequestBuilder<?> request, UUID member) throws Exception {
		return this.mvc.perform(request.header("Authorization", "Bearer " + TestTokens.create(member, "MEMBER")));
	}

	private ResultActions asAdmin(String query) throws Exception {
		return this.mvc.perform(get("/api/v1/admin/borrowings" + query).header("Authorization",
				"Bearer " + TestTokens.create(ADMIN, "ADMIN")));
	}

	private AbstractMockHttpServletRequestBuilder<?> withBody(AbstractMockHttpServletRequestBuilder<?> request,
			Map<String, String> body) {
		return request.contentType(MediaType.APPLICATION_JSON).content(this.json.writeValueAsString(body));
	}

}
