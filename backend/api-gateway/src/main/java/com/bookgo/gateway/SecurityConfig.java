package com.bookgo.gateway;

import java.nio.charset.StandardCharsets;

import javax.crypto.spec.SecretKeySpec;

import reactor.core.publisher.Mono;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.cloud.gateway.config.GlobalCorsProperties;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.HttpStatus;
import org.springframework.security.config.Customizer;
import org.springframework.security.config.annotation.web.reactive.EnableWebFluxSecurity;
import org.springframework.security.config.web.server.ServerHttpSecurity;
import org.springframework.security.oauth2.jose.jws.MacAlgorithm;
import org.springframework.security.oauth2.jwt.NimbusReactiveJwtDecoder;
import org.springframework.security.oauth2.jwt.ReactiveJwtDecoder;
import org.springframework.security.web.server.SecurityWebFilterChain;
import org.springframework.security.web.server.ServerAuthenticationEntryPoint;
import org.springframework.security.web.server.authorization.ServerAccessDeniedHandler;
import org.springframework.security.web.server.context.NoOpServerSecurityContextRepository;
import org.springframework.security.web.server.firewall.ServerExchangeRejectedHandler;
import org.springframework.web.cors.reactive.UrlBasedCorsConfigurationSource;
import org.springframework.web.server.ResponseStatusException;

/** First check of the token. The services check it again, with the rights on each resource. */
@Configuration
@EnableWebFluxSecurity
public class SecurityConfig {

	// Both end in GatewayErrorHandler, which writes the common error format.
	private static final ServerAuthenticationEntryPoint UNAUTHENTICATED = (exchange, ex) -> Mono
		.error(new ResponseStatusException(HttpStatus.UNAUTHORIZED, null, ex));

	private static final ServerAccessDeniedHandler ACCESS_DENIED = (exchange, ex) -> Mono
		.error(new ResponseStatusException(HttpStatus.FORBIDDEN, null, ex));

	@Bean
	SecurityWebFilterChain security(ServerHttpSecurity http, GlobalCorsProperties corsProperties) {
		// Before the token check: a browser sends no token with its preflight request, and it hides from the
		// application an error that has no CORS header.
		UrlBasedCorsConfigurationSource cors = new UrlBasedCorsConfigurationSource();
		cors.setCorsConfigurations(corsProperties.getCorsConfigurations());
		return http.cors((spec) -> spec.configurationSource(cors))
			.authorizeExchange((exchanges) -> exchanges
				.pathMatchers("/api/v1/auth/register", "/api/v1/auth/login", "/actuator/health")
				.permitAll()
				.pathMatchers("/api/v1/admin/**")
				.hasRole("ADMIN")
				.anyExchange()
				.authenticated())
			.oauth2ResourceServer((server) -> server.jwt(Customizer.withDefaults())
				.authenticationEntryPoint(UNAUTHENTICATED)
				.accessDeniedHandler(ACCESS_DENIED))
			.exceptionHandling((handling) -> handling.authenticationEntryPoint(UNAUTHENTICATED)
				.accessDeniedHandler(ACCESS_DENIED))
			.securityContextRepository(NoOpServerSecurityContextRepository.getInstance())
			// No cookie identifies the user, so there is nothing to forge.
			.csrf(ServerHttpSecurity.CsrfSpec::disable)
			.httpBasic(ServerHttpSecurity.HttpBasicSpec::disable)
			.formLogin(ServerHttpSecurity.FormLoginSpec::disable)
			.logout(ServerHttpSecurity.LogoutSpec::disable)
			.build();
	}

	/** Suspicious paths, such as those with "..", are refused before any routing. */
	@Bean
	ServerExchangeRejectedHandler rejectedRequests() {
		return (exchange, ex) -> Mono.error(new ResponseStatusException(HttpStatus.BAD_REQUEST, null, ex));
	}

	@Bean
	ReactiveJwtDecoder jwtDecoder(@Value("${bookgo.jwt.secret}") String secret) {
		byte[] key = secret.getBytes(StandardCharsets.UTF_8);
		if (key.length < 32) {
			throw new IllegalStateException("JWT_SECRET must have at least 32 characters");
		}
		return NimbusReactiveJwtDecoder.withSecretKey(new SecretKeySpec(key, "HmacSHA256"))
			.macAlgorithm(MacAlgorithm.HS256)
			.build();
	}

}
