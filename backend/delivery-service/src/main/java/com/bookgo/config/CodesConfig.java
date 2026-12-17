package com.bookgo.config;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.scheduling.annotation.EnableScheduling;
import org.springframework.security.crypto.encrypt.Encryptors;
import org.springframework.security.crypto.encrypt.TextEncryptor;

@Configuration
@EnableScheduling
public class CodesConfig {

	private static final int MINIMUM_LENGTH = 32;

	/** Not a secret. It protects weak passwords, and the key is a long random one. */
	private static final String SALT = "626f6f6b676f2d636f646573";

	/** AES-256 in GCM mode. The key stays out of the database and of Git: without it, the stored codes are lost. */
	@Bean
	TextEncryptor codeEncryptor(@Value("${bookgo.codes.encryption-key}") String key) {
		if (key.length() < MINIMUM_LENGTH) {
			throw new IllegalStateException("CODES_ENCRYPTION_KEY needs " + MINIMUM_LENGTH + " characters or more");
		}
		return Encryptors.delux(key, SALT);
	}

}
