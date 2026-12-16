package com.bookgo;

import static org.assertj.core.api.Assertions.assertThat;
import static org.hamcrest.Matchers.contains;
import static org.hamcrest.Matchers.containsInAnyOrder;
import static org.hamcrest.Matchers.containsString;
import static org.hamcrest.Matchers.nullValue;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.multipart;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import java.awt.Color;
import java.awt.Graphics2D;
import java.awt.image.BufferedImage;
import java.io.ByteArrayInputStream;
import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.nio.ByteBuffer;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.time.Duration;
import java.time.Instant;
import java.util.Arrays;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.stream.Stream;
import java.util.zip.CRC32;

import javax.crypto.spec.SecretKeySpec;
import javax.imageio.ImageIO;

import com.jayway.jsonpath.JsonPath;
import org.junit.jupiter.api.AfterAll;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.CsvSource;
import org.junit.jupiter.params.provider.ValueSource;
import tools.jackson.databind.json.JsonMapper;

import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.context.annotation.Import;
import org.springframework.http.HttpMethod;
import org.springframework.http.MediaType;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.mock.web.MockMultipartFile;
import org.springframework.security.oauth2.jwt.JwtClaimsSet;
import org.springframework.security.oauth2.jwt.JwtEncoderParameters;
import org.springframework.security.oauth2.jwt.NimbusJwtEncoder;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultActions;
import org.springframework.test.web.servlet.request.AbstractMockHttpServletRequestBuilder;

/** Books and covers, through the real security filters, database and calls to a small server in place of user-service. */
@SpringBootTest
@AutoConfigureMockMvc
@Import(TestDatabase.class)
class BookApiTests {

	private static final String BOOKS = "/api/v1/books";

	private static final UUID SALMA = UUID.fromString("10000000-0000-4000-8000-000000000001");

	private static final UUID YOUSSEF = UUID.fromString("10000000-0000-4000-8000-000000000002");

	private static final FakeUserService users = new FakeUserService();

	@Autowired
	private MockMvc mvc;

	@Autowired
	private JdbcTemplate jdbc;

	@Autowired
	private JsonMapper json;

	@Value("${bookgo.covers.folder}")
	private Path covers;

	@DynamicPropertySource
	static void userService(DynamicPropertyRegistry registry) {
		registry.add("spring.cloud.discovery.client.simple.instances.user-service[0].uri", users::url);
	}

	@AfterAll
	static void stopUserService() {
		users.stop();
	}

	@BeforeEach
	void startEmpty() throws IOException {
		this.jdbc.update("delete from books");
		for (Path cover : coverFiles()) {
			Files.delete(cover);
		}
		users.reset();
		users.addAccount(SALMA, "Salma Bennani", true);
		users.addAccount(YOUSSEF, "Youssef Amrani", true);
	}

	// Publication

	@Test
	void memberPublishesABook() throws Exception {
		Map<String, String> body = book(" La Boîte à merveilles ", "Ahmed Sefrioui");
		body.put("ownerId", YOUSSEF.toString());
		body.put("status", "BORROWED");

		perform(withBody(post(BOOKS), body), SALMA).andExpect(status().isCreated())
			.andExpect(jsonPath("$.length()").value(10))
			.andExpect(jsonPath("$.id").isNotEmpty())
			.andExpect(jsonPath("$.ownerId").value(SALMA.toString()))
			.andExpect(jsonPath("$.ownerName").value("Salma Bennani"))
			.andExpect(jsonPath("$.title").value("La Boîte à merveilles"))
			.andExpect(jsonPath("$.author").value("Ahmed Sefrioui"))
			.andExpect(jsonPath("$.category").value("NOVEL"))
			.andExpect(jsonPath("$.description").value("Quelques pages cornées."))
			.andExpect(jsonPath("$.condition").value("GOOD"))
			.andExpect(jsonPath("$.coverUrl").value(nullValue()))
			.andExpect(jsonPath("$.status").value("AVAILABLE"));
	}

	@ParameterizedTest
	@CsvSource({ "title,'  '", "title,", "author,''", "category,", "description,' '", "condition," })
	void missingFieldIsNamed(String field, String value) throws Exception {
		Map<String, String> body = book("Atomic Habits", "James Clear");
		body.put(field, value);

		perform(withBody(post(BOOKS), body), SALMA).andExpect(status().isBadRequest())
			.andExpect(jsonPath("$.code").value("VALIDATION_ERROR"))
			.andExpect(jsonPath("$.fieldErrors.length()").value(1))
			.andExpect(jsonPath("$.fieldErrors[0].field").value(field))
			.andExpect(jsonPath("$.fieldErrors[0].message").isNotEmpty());
	}

	@ParameterizedTest
	@CsvSource({ "title,200", "author,150", "description,1000" })
	void longestTextIsAcceptedAndOneMoreCharacterIsNot(String field, int max) throws Exception {
		Map<String, String> body = book("Atomic Habits", "James Clear");
		body.put(field, "é".repeat(max));
		perform(withBody(post(BOOKS), body), SALMA).andExpect(status().isCreated());

		body.put(field, "é".repeat(max + 1));
		perform(withBody(post(BOOKS), body), SALMA).andExpect(status().isBadRequest())
			.andExpect(jsonPath("$.fieldErrors[0].field").value(field));
	}

	@ParameterizedTest
	@ValueSource(strings = { "category", "condition" })
	void unknownValueIsRefused(String field) throws Exception {
		Map<String, String> body = book("Atomic Habits", "James Clear");
		body.put(field, "COOKING");

		perform(withBody(post(BOOKS), body), SALMA).andExpect(status().isBadRequest())
			.andExpect(jsonPath("$.code").value("INVALID_REQUEST"));
	}

	@Test
	void changesNeedAnActiveAccount() throws Exception {
		String id = publish(SALMA, "Atomic Habits", "James Clear");
		users.addAccount(SALMA, "Salma Bennani", false);

		for (ResultActions refused : allChanges(id)) {
			refused.andExpect(status().isForbidden()).andExpect(jsonPath("$.code").value("ACCOUNT_INACTIVE"));
		}
		users.reset();
		for (ResultActions refused : allChanges(id)) {
			refused.andExpect(status().isUnauthorized()).andExpect(jsonPath("$.code").value("UNAUTHENTICATED"));
		}
		assertThat(this.jdbc.queryForObject("select status from books", String.class)).isEqualTo("AVAILABLE");
	}

	@Test
	void withoutUserServiceTheCatalogueStillWorks() throws Exception {
		String id = publish(SALMA, "Atomic Habits", "James Clear");
		users.breakDown();

		for (ResultActions refused : allChanges(id)) {
			refused.andExpect(status().isServiceUnavailable())
				.andExpect(jsonPath("$.code").value("SERVICE_UNAVAILABLE"));
		}
		int calls = users.calls();
		search(YOUSSEF, "").andExpect(jsonPath("$.content[0].ownerName").value("Salma Bennani"));
		perform(get(BOOKS + "/" + id), YOUSSEF).andExpect(status().isOk());
		assertThat(users.calls()).isEqualTo(calls);
	}

	@Test
	void newNameOfTheOwnerReachesAllTheirBooks() throws Exception {
		publish(SALMA, "Atomic Habits", "James Clear");
		publish(YOUSSEF, "Le Passé simple", "Driss Chraïbi");
		users.addAccount(SALMA, "Salma B.", true);
		publish(SALMA, "La Civilisation, ma mère !...", "Driss Chraïbi");

		search(SALMA, "").andExpect(
				jsonPath("$.content[*].ownerName", containsInAnyOrder("Salma B.", "Youssef Amrani", "Salma B.")));
	}

	// Catalogue

	@Test
	void searchFindsTitlesAndAuthorsWhateverTheirCase() throws Exception {
		publish(SALMA, "La Boîte à merveilles", "Ahmed Sefrioui");
		publish(SALMA, "الخبز الحافي", "محمد شكري");
		publish(SALMA, "100% Darija", "Auteur_inconnu");

		for (String text : List.of("BOÎTE", "sefrioui", " merveilles ")) {
			search(YOUSSEF, "?q={q}", text).andExpect(jsonPath("$.content[*].title", contains("La Boîte à merveilles")));
		}
		search(YOUSSEF, "?q={q}", "شكري").andExpect(jsonPath("$.content[*].title", contains("الخبز الحافي")));
		// These characters mean "anything" in SQL, but not here.
		search(YOUSSEF, "?q={q}", "%").andExpect(jsonPath("$.content[*].title", contains("100% Darija")));
		search(YOUSSEF, "?q={q}", "_").andExpect(jsonPath("$.content[*].title", contains("100% Darija")));
		search(YOUSSEF, "?q={q}", "\\").andExpect(jsonPath("$.totalElements").value(0));
		search(YOUSSEF, "?q=").andExpect(jsonPath("$.totalElements").value(3));
	}

	@Test
	void categoryAndTextAreCombined() throws Exception {
		publish(SALMA, "La Boîte à merveilles", "Ahmed Sefrioui");
		Map<String, String> history = book("Histoire du Maroc", "Ahmed Tahiri");
		history.put("category", "HISTORY");
		perform(withBody(post(BOOKS), history), SALMA);

		search(YOUSSEF, "?category=HISTORY").andExpect(jsonPath("$.content[*].title", contains("Histoire du Maroc")));
		search(YOUSSEF, "?category=HISTORY&q=ahmed").andExpect(jsonPath("$.totalElements").value(1));
		search(YOUSSEF, "?category=COMICS&q=ahmed").andExpect(jsonPath("$.totalElements").value(0));
	}

	@Test
	void catalogueIsPagedFromTheNewestBook() throws Exception {
		for (int i = 1; i <= 5; i++) {
			publish(SALMA, "Livre " + i, "Auteur");
		}

		search(YOUSSEF, "?size=2").andExpect(jsonPath("$.length()").value(4))
			.andExpect(jsonPath("$.content[*].title", contains("Livre 5", "Livre 4")))
			.andExpect(jsonPath("$.page").value(0))
			.andExpect(jsonPath("$.size").value(2))
			.andExpect(jsonPath("$.totalElements").value(5));
		search(YOUSSEF, "?size=2&page=2").andExpect(jsonPath("$.content[*].title", contains("Livre 1")));
		search(YOUSSEF, "?size=2&page=9").andExpect(jsonPath("$.content").isEmpty());
		search(YOUSSEF, "").andExpect(jsonPath("$.size").value(20));
	}

	@ParameterizedTest
	@ValueSource(strings = { "page=-1", "size=0", "size=101", "category=COOKING", "owner=somebody" })
	void invalidSearchIsRefused(String query) throws Exception {
		perform(get(BOOKS + "?" + query), SALMA).andExpect(status().isBadRequest())
			.andExpect(jsonPath("$.code").value("INVALID_REQUEST"));
	}

	@Test
	void catalogueShowsAvailableBooksAndTheLibraryShowsAll() throws Exception {
		for (String status : List.of("AVAILABLE", "RESERVED", "BORROWED", "UNAVAILABLE")) {
			setStatus(publish(SALMA, status, "Auteur"), status);
		}
		publish(YOUSSEF, "Un autre", "Auteur");

		search(SALMA, "").andExpect(jsonPath("$.content[*].title", contains("Un autre", "AVAILABLE")));
		search(SALMA, "?owner=me").andExpect(
				jsonPath("$.content[*].status", contains("UNAVAILABLE", "BORROWED", "RESERVED", "AVAILABLE")));
		search(SALMA, "?owner=me&q=reserved").andExpect(jsonPath("$.totalElements").value(1));
	}

	// Detail, modification and withdrawal

	@Test
	void ownerChangesTheirBook() throws Exception {
		String id = publish(SALMA, "Atomic Habits", "James Clear");
		Map<String, String> body = book("Un rien peut tout changer", "James Clear");
		body.put("category", "SELF_HELP");
		body.put("condition", "WORN");

		perform(withBody(put(BOOKS + "/" + id), body), SALMA).andExpect(status().isOk())
			.andExpect(jsonPath("$.title").value("Un rien peut tout changer"));

		perform(get(BOOKS + "/" + id), YOUSSEF).andExpect(jsonPath("$.title").value("Un rien peut tout changer"))
			.andExpect(jsonPath("$.category").value("SELF_HELP"))
			.andExpect(jsonPath("$.condition").value("WORN"));
		body.put("title", "");
		perform(withBody(put(BOOKS + "/" + id), body), SALMA).andExpect(status().isBadRequest());
	}

	@Test
	void anotherMemberChangesNothing() throws Exception {
		String id = publish(YOUSSEF, "Atomic Habits", "James Clear");

		for (ResultActions refused : List.of(update(id), withdraw(id), sendCover(id, jpeg(60, 90)))) {
			refused.andExpect(status().isForbidden()).andExpect(jsonPath("$.code").value("ACCESS_DENIED"));
		}
		perform(get(BOOKS + "/" + id), SALMA).andExpect(jsonPath("$.status").value("AVAILABLE"));
		assertThat(coverFiles()).isEmpty();
	}

	@Test
	void unknownBookIsNotFound() throws Exception {
		String id = UUID.randomUUID().toString();

		for (ResultActions refused : List.of(perform(get(BOOKS + "/" + id), SALMA), update(id), withdraw(id),
				sendCover(id, jpeg(60, 90)), perform(get(BOOKS + "/" + id + "/cover"), SALMA))) {
			refused.andExpect(status().isNotFound()).andExpect(jsonPath("$.code").value("NOT_FOUND"));
		}
		perform(get(BOOKS + "/not-an-id"), SALMA).andExpect(status().isBadRequest());
	}

	@Test
	void withdrawnBookExistsOnlyForItsOwner() throws Exception {
		String id = publish(SALMA, "Atomic Habits", "James Clear");
		sendCover(id, jpeg(60, 90)).andExpect(status().isOk());

		withdraw(id).andExpect(status().isNoContent());
		withdraw(id).andExpect(status().isNoContent());

		perform(get(BOOKS + "/" + id), SALMA).andExpect(jsonPath("$.status").value("UNAVAILABLE"));
		perform(get(BOOKS + "/" + id + "/cover"), SALMA).andExpect(status().isOk());
		search(SALMA, "").andExpect(jsonPath("$.totalElements").value(0));
		for (String path : List.of("", "/cover")) {
			perform(get(BOOKS + "/" + id + path), YOUSSEF).andExpect(status().isNotFound());
		}
		perform(delete(BOOKS + "/" + id), YOUSSEF).andExpect(status().isNotFound());
		for (ResultActions refused : List.of(update(id), sendCover(id, jpeg(60, 90)))) {
			refused.andExpect(status().isConflict()).andExpect(jsonPath("$.code").value("BOOK_UNAVAILABLE"));
		}
	}

	@ParameterizedTest
	@ValueSource(strings = { "RESERVED", "BORROWED" })
	void reservedOrBorrowedBookCannotBeWithdrawn(String status) throws Exception {
		String id = publish(SALMA, "Atomic Habits", "James Clear");
		setStatus(id, status);

		withdraw(id).andExpect(status().isConflict()).andExpect(jsonPath("$.code").value("BOOK_UNAVAILABLE"));

		update(id).andExpect(status().isOk()).andExpect(jsonPath("$.status").value(status));
	}

	// Covers

	@Test
	void coverIsStoredServedAndReplaced() throws Exception {
		String id = publish(SALMA, "Atomic Habits", "James Clear");

		String first = coverUrl(sendCover(id, jpeg(60, 90)).andExpect(status().isOk()));
		assertThat(first).startsWith("/books/" + id + "/cover?v=");
		perform(get("/api/v1" + first), YOUSSEF).andExpect(status().isOk())
			.andExpect(content().contentType(MediaType.IMAGE_JPEG))
			.andExpect(header().string("Cache-Control", containsString("private")))
			.andExpect(header().string("X-Content-Type-Options", "nosniff"));
		search(YOUSSEF, "").andExpect(jsonPath("$.content[0].coverUrl").value(first));

		String second = coverUrl(sendCover(id, png(60, 90)).andExpect(status().isOk()));
		assertThat(second).isNotEqualTo(first);
		assertThat(coverFiles()).hasSize(1);
		// Changing the texts keeps the photo.
		update(id).andExpect(jsonPath("$.coverUrl").value(second));
	}

	@Test
	void bigPhotoIsReduced() throws Exception {
		String id = publish(SALMA, "Atomic Habits", "James Clear");

		sendCover(id, jpeg(3000, 4000)).andExpect(status().isOk());
		BufferedImage cover = readCover(id);

		assertThat(cover.getWidth()).isEqualTo(900);
		assertThat(cover.getHeight()).isEqualTo(1200);
	}

	/** Orientation 6: the phone was held upright, and the sensor wrote the picture on its side. */
	@Test
	void photoIsTurnedUprightAndLosesItsHiddenData() throws Exception {
		String id = publish(SALMA, "Atomic Habits", "James Clear");
		byte[] photo = withExif(jpeg(90, 60), 6);
		assertThat(new String(photo, StandardCharsets.ISO_8859_1)).contains("GPS 34.0209 -6.8416");

		sendCover(id, photo).andExpect(status().isOk());
		BufferedImage cover = readCover(id);

		assertThat(cover.getWidth()).isEqualTo(60);
		assertThat(cover.getHeight()).isEqualTo(90);
		// The red left side of the file is the top of the photo.
		assertThat(new Color(cover.getRGB(30, 10)).getRed()).isGreaterThan(200);
		assertThat(new Color(cover.getRGB(30, 80)).getRed()).isLessThan(60);
		assertThat(Files.readString(coverFiles().getFirst(), StandardCharsets.ISO_8859_1)).doesNotContain("Exif", "GPS");
	}

	@ParameterizedTest
	@CsvSource({ "1,red", "2,blue", "3,blue", "4,red" })
	void photoIsTurnedWhateverItsOrientation(int orientation, String left) throws Exception {
		String id = publish(SALMA, "Atomic Habits", "James Clear");
		sendCover(id, withExif(jpeg(90, 60), orientation)).andExpect(status().isOk());

		Color color = new Color(readCover(id).getRGB(10, 30));

		assertThat((color.getRed() > color.getBlue()) ? "red" : "blue").isEqualTo(left);
	}

	@ParameterizedTest
	@CsvSource({ "5,red", "6,red", "7,blue", "8,blue" })
	void photoOnItsSideIsTurned(int orientation, String top) throws Exception {
		String id = publish(SALMA, "Atomic Habits", "James Clear");
		sendCover(id, withExif(jpeg(90, 60), orientation)).andExpect(status().isOk());

		Color color = new Color(readCover(id).getRGB(30, 10));

		assertThat((color.getRed() > color.getBlue()) ? "red" : "blue").isEqualTo(top);
	}

	@Test
	void fileThatIsNotAPhotoIsRefusedAndKeepsTheOldCover() throws Exception {
		String id = publish(SALMA, "Atomic Habits", "James Clear");
		String cover = coverUrl(sendCover(id, jpeg(60, 90)));
		byte[] gif = image(60, 90, "gif");
		byte[] cut = Arrays.copyOf(png(60, 90), 60);
		byte[] script = "<html><script>alert(1)</script></html>".getBytes(StandardCharsets.UTF_8);
		byte[] webp = "RIFF....WEBPVP8 ".getBytes(StandardCharsets.US_ASCII);

		for (byte[] refused : List.of(gif, cut, script, webp, new byte[0], hugePng())) {
			sendCover(id, refused).andExpect(status().isBadRequest())
				.andExpect(jsonPath("$.code").value("INVALID_COVER"))
				.andExpect(jsonPath("$.message").value(containsString("JPEG ou PNG")));
		}
		perform(multipart(HttpMethod.PUT, BOOKS + "/" + id + "/cover"), SALMA).andExpect(status().isBadRequest())
			.andExpect(jsonPath("$.code").value("INVALID_COVER"));
		perform(get(BOOKS + "/" + id), SALMA).andExpect(jsonPath("$.coverUrl").value(cover));
		assertThat(coverFiles()).hasSize(1);
	}

	@Test
	void bookWithoutACoverHasNoImage() throws Exception {
		String id = publish(SALMA, "Atomic Habits", "James Clear");

		perform(get(BOOKS + "/" + id + "/cover"), SALMA).andExpect(status().isNotFound())
			.andExpect(content().contentTypeCompatibleWith(MediaType.APPLICATION_JSON))
			.andExpect(jsonPath("$.code").value("NOT_FOUND"));
	}

	// Access and documentation

	@Test
	void booksAreForMembers() throws Exception {
		this.mvc.perform(get(BOOKS)).andExpect(status().isUnauthorized());
		this.mvc.perform(get(BOOKS).header("Authorization", "Bearer " + token(SALMA, "ADMIN")))
			.andExpect(status().isForbidden())
			.andExpect(jsonPath("$.code").value("ACCESS_DENIED"));
	}

	@Test
	void openApiDescribesTheRoutes() throws Exception {
		this.mvc.perform(get("/v3/api-docs"))
			.andExpect(status().isOk())
			.andExpect(jsonPath("$.paths['/api/v1/books'].post.responses['201']").exists())
			.andExpect(jsonPath("$.paths['/api/v1/books'].get.parameters[*].name",
					containsInAnyOrder("q", "category", "owner", "page", "size")))
			.andExpect(jsonPath("$.paths['/api/v1/books/{id}'].delete.responses['204']").exists())
			.andExpect(jsonPath("$.paths['/api/v1/books/{id}'].put").exists())
			.andExpect(jsonPath("$.paths['/api/v1/books/{id}/cover'].put.requestBody.content['multipart/form-data']")
				.exists())
			.andExpect(jsonPath("$.paths['/api/v1/books/{id}/cover'].get.responses['200'].content['image/jpeg']")
				.exists());
	}

	private List<ResultActions> allChanges(String id) throws Exception {
		return List.of(perform(withBody(post(BOOKS), book("Un livre", "Auteur")), SALMA), update(id), withdraw(id),
				sendCover(id, jpeg(60, 90)));
	}

	private String publish(UUID owner, String title, String author) throws Exception {
		String body = perform(withBody(post(BOOKS), book(title, author)), owner).andExpect(status().isCreated())
			.andReturn()
			.getResponse()
			.getContentAsString();
		return JsonPath.read(body, "$.id");
	}

	private ResultActions search(UUID member, String query, Object... values) throws Exception {
		return perform(get(BOOKS + query, values), member).andExpect(status().isOk());
	}

	private ResultActions update(String id) throws Exception {
		return perform(withBody(put(BOOKS + "/" + id), book("Nouveau titre", "James Clear")), SALMA);
	}

	private ResultActions withdraw(String id) throws Exception {
		return perform(delete(BOOKS + "/" + id), SALMA);
	}

	private ResultActions sendCover(String id, byte[] image) throws Exception {
		// The announced name and type are always right: only the content can be refused.
		var file = new MockMultipartFile("file", "photo.jpg", "image/jpeg", image);
		return perform(multipart(HttpMethod.PUT, BOOKS + "/" + id + "/cover").file(file), SALMA);
	}

	private void setStatus(String id, String status) {
		this.jdbc.update("update books set status = ? where id = ?", status, UUID.fromString(id));
	}

	private static String coverUrl(ResultActions result) throws Exception {
		return JsonPath.read(result.andReturn().getResponse().getContentAsString(), "$.coverUrl");
	}

	private BufferedImage readCover(String id) throws Exception {
		byte[] body = perform(get(BOOKS + "/" + id + "/cover"), SALMA).andExpect(status().isOk())
			.andReturn()
			.getResponse()
			.getContentAsByteArray();
		return ImageIO.read(new ByteArrayInputStream(body));
	}

	private List<Path> coverFiles() throws IOException {
		try (Stream<Path> files = Files.list(this.covers)) {
			return files.toList();
		}
	}

	private static Map<String, String> book(String title, String author) {
		return new HashMap<>(Map.of("title", title, "author", author, "category", "NOVEL", "description",
				"Quelques pages cornées.", "condition", "GOOD"));
	}

	private ResultActions perform(AbstractMockHttpServletRequestBuilder<?> request, UUID member) throws Exception {
		return this.mvc.perform(request.header("Authorization", "Bearer " + token(member, "MEMBER")));
	}

	private AbstractMockHttpServletRequestBuilder<?> withBody(AbstractMockHttpServletRequestBuilder<?> request,
			Map<String, String> body) {
		return request.contentType(MediaType.APPLICATION_JSON).content(this.json.writeValueAsString(body));
	}

	/** Signed like the tokens of user-service, with the secret of src/test/resources/application.yml. */
	private static String token(UUID user, String role) {
		byte[] secret = "test-secret-with-more-than-32-characters".getBytes(StandardCharsets.UTF_8);
		JwtClaimsSet claims = JwtClaimsSet.builder()
			.subject(user.toString())
			.claim("roles", List.of(role))
			.issuedAt(Instant.now())
			.expiresAt(Instant.now().plus(Duration.ofHours(3)))
			.build();
		return NimbusJwtEncoder.withSecretKey(new SecretKeySpec(secret, "HmacSHA256"))
			.build()
			.encode(JwtEncoderParameters.from(claims))
			.getTokenValue();
	}

	private static byte[] jpeg(int width, int height) {
		return image(width, height, "jpeg");
	}

	private static byte[] png(int width, int height) {
		return image(width, height, "png");
	}

	/** Red on the left, blue on the right. */
	private static byte[] image(int width, int height, String format) {
		BufferedImage image = new BufferedImage(width, height, BufferedImage.TYPE_INT_RGB);
		Graphics2D graphics = image.createGraphics();
		graphics.setColor(Color.RED);
		graphics.fillRect(0, 0, width / 2, height);
		graphics.setColor(Color.BLUE);
		graphics.fillRect(width / 2, 0, width - width / 2, height);
		graphics.dispose();
		var bytes = new ByteArrayOutputStream();
		try {
			assertThat(ImageIO.write(image, format, bytes)).isTrue();
		}
		catch (IOException ex) {
			throw new IllegalStateException(ex);
		}
		return bytes.toByteArray();
	}

	/** Adds the hidden data of a phone: the orientation, then a position. */
	private static byte[] withExif(byte[] jpeg, int orientation) {
		byte[] position = "GPS 34.0209 -6.8416".getBytes(StandardCharsets.US_ASCII);
		ByteBuffer exif = ByteBuffer.allocate(6 + 8 + 2 + 12 + 4 + position.length);
		exif.put("Exif\0\0".getBytes(StandardCharsets.US_ASCII));
		exif.put("MM".getBytes(StandardCharsets.US_ASCII)).putShort((short) 42).putInt(8);
		exif.putShort((short) 1);
		exif.putShort((short) 0x0112).putShort((short) 3).putInt(1).putShort((short) orientation).putShort((short) 0);
		exif.putInt(0).put(position);
		return ByteBuffer.allocate(jpeg.length + 4 + exif.capacity())
			.put(jpeg, 0, 2)
			.putShort((short) 0xFFE1)
			.putShort((short) (exif.capacity() + 2))
			.put(exif.array())
			.put(jpeg, 2, jpeg.length - 2)
			.array();
	}

	/** A small file that announces 30 000 x 30 000 pixels. */
	private static byte[] hugePng() {
		byte[] png = png(60, 90);
		ByteBuffer.wrap(png).putInt(16, 30_000).putInt(20, 30_000);
		var crc = new CRC32();
		crc.update(png, 12, 17);
		ByteBuffer.wrap(png).putInt(29, (int) crc.getValue());
		return png;
	}

}
