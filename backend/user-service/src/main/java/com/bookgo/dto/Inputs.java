package com.bookgo.dto;

import java.util.Locale;

/** Cleans what users type, before it is validated. */
final class Inputs {

	static final String EMAIL_PATTERN = "[^@\\s]+@[^@\\s]+\\.[^@\\s.]+";

	static final String PHONE_PATTERN = "\\+?[0-9]{9,15}";

	private Inputs() {
	}

	static String text(String value) {
		return (value == null) ? null : value.strip();
	}

	/** An empty text is the same as no text. */
	static String optionalText(String value) {
		return (value == null || value.isBlank()) ? null : value.strip();
	}

	static String email(String value) {
		return (value == null) ? null : value.strip().toLowerCase(Locale.ROOT);
	}

	/** "06 12-34.56.78" becomes "0612345678". */
	static String phone(String value) {
		return (value == null) ? null : value.replaceAll("[\\s.-]", "");
	}

}
