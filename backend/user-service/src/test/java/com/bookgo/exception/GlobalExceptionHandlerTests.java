package com.bookgo.exception;

import static org.hamcrest.Matchers.containsString;
import static org.hamcrest.Matchers.not;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import org.junit.jupiter.api.Test;

import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RestController;

class GlobalExceptionHandlerTests {

	private final MockMvc mvc = MockMvcBuilders.standaloneSetup(new FailingController())
		.setControllerAdvice(new GlobalExceptionHandler())
		.build();

	@Test
	void businessErrorKeepsItsStatusCodeAndMessage() throws Exception {
		this.mvc.perform(get("/business"))
			.andExpect(status().isConflict())
			.andExpect(jsonPath("$.code").value("EMAIL_ALREADY_EXISTS"))
			.andExpect(jsonPath("$.message").value("Adresse email déjà utilisée."))
			.andExpect(jsonPath("$.fieldErrors").isEmpty())
			.andExpect(jsonPath("$.traceId").isNotEmpty());
	}

	@Test
	void invalidFieldIsNamed() throws Exception {
		this.mvc.perform(post("/validated").contentType(MediaType.APPLICATION_JSON).content("{\"name\":\"\"}"))
			.andExpect(status().isBadRequest())
			.andExpect(jsonPath("$.code").value("VALIDATION_ERROR"))
			.andExpect(jsonPath("$.fieldErrors[0].field").value("name"))
			.andExpect(jsonPath("$.fieldErrors[0].message").value("Le nom est obligatoire."));
	}

	@Test
	void unreadableBodyIsAnInvalidRequest() throws Exception {
		this.mvc.perform(post("/validated").contentType(MediaType.APPLICATION_JSON).content("{"))
			.andExpect(status().isBadRequest())
			.andExpect(jsonPath("$.code").value("INVALID_REQUEST"));
	}

	@Test
	void unexpectedErrorDoesNotLeakItsCause() throws Exception {
		this.mvc.perform(get("/unexpected"))
			.andExpect(status().isInternalServerError())
			.andExpect(jsonPath("$.code").value("INTERNAL_ERROR"))
			.andExpect(content().string(not(containsString("internal detail"))));
	}

	@RestController
	static class FailingController {

		record Body(@NotBlank(message = "Le nom est obligatoire.") String name) {
		}

		@GetMapping("/business")
		void business() {
			throw new BusinessException(HttpStatus.CONFLICT, "EMAIL_ALREADY_EXISTS", "Adresse email déjà utilisée.");
		}

		@PostMapping("/validated")
		void validated(@Valid @RequestBody Body body) {
		}

		@GetMapping("/unexpected")
		void unexpected() {
			throw new IllegalStateException("internal detail");
		}

	}

}
