package com.bookgo.security;

import jakarta.servlet.DispatcherType;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.HttpMethod;
import org.springframework.security.config.Customizer;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configurers.AbstractHttpConfigurer;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.web.SecurityFilterChain;

@Configuration
public class SecurityConfig {

	@Bean
	SecurityFilterChain publicApi(HttpSecurity http, SecurityErrorHandler errors) {
		return http
			.authorizeHttpRequests((requests) -> requests.dispatcherTypeMatchers(DispatcherType.ERROR)
				.permitAll()
				.requestMatchers("/actuator/health", "/v3/api-docs/**", "/swagger-ui/**", "/swagger-ui.html")
				.permitAll()
				// No other service calls this one. A first internal endpoint would need its own filter chain, as in
				// user-service.
				.requestMatchers("/internal/**")
				.denyAll()
				.requestMatchers("/api/v1/admin/**")
				.hasRole("ADMIN")
				.requestMatchers("/api/v1/deliveries/available", "/api/v1/deliveries/*/accept",
						"/api/v1/deliveries/*/refuse", "/api/v1/deliveries/*/verify-pickup",
						"/api/v1/deliveries/*/start", "/api/v1/deliveries/*/verify-delivery",
						"/api/v1/deliveries/*/payment", "/api/v1/deliveries/*/failure")
				.hasRole("DRIVER")
				// An administrator reads one delivery. A driver is also a member.
				.requestMatchers(HttpMethod.GET, "/api/v1/pricing", "/api/v1/deliveries/*")
				.hasAnyRole("MEMBER", "ADMIN")
				.requestMatchers("/api/v1/deliveries/**", "/api/v1/incidents")
				.hasRole("MEMBER")
				.anyRequest()
				.authenticated())
			.oauth2ResourceServer((server) -> server.jwt(Customizer.withDefaults())
				.authenticationEntryPoint(errors)
				.accessDeniedHandler(errors))
			.exceptionHandling((handling) -> handling.authenticationEntryPoint(errors).accessDeniedHandler(errors))
			.sessionManagement((session) -> session.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
			// No cookie identifies the user, so there is nothing to forge.
			.csrf(AbstractHttpConfigurer::disable)
			.build();
	}

}
