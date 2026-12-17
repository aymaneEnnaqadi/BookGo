package com.bookgo;

import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

import javax.crypto.spec.SecretKeySpec;

import org.springframework.security.oauth2.jwt.JwtClaimsSet;
import org.springframework.security.oauth2.jwt.JwtEncoderParameters;
import org.springframework.security.oauth2.jwt.NimbusJwtEncoder;

/** Signed like the tokens of user-service, with the secret of src/test/resources/application.yml. */
final class TestTokens {

	private TestTokens() {
	}

	static String create(UUID user, String... roles) {
		byte[] secret = "test-secret-with-more-than-32-characters".getBytes(StandardCharsets.UTF_8);
		JwtClaimsSet claims = JwtClaimsSet.builder()
			.subject(user.toString())
			.claim("roles", List.of(roles))
			.issuedAt(Instant.now())
			.expiresAt(Instant.now().plus(Duration.ofHours(3)))
			.build();
		return NimbusJwtEncoder.withSecretKey(new SecretKeySpec(secret, "HmacSHA256"))
			.build()
			.encode(JwtEncoderParameters.from(claims))
			.getTokenValue();
	}

}
