package com.bookgo.security;

import jakarta.servlet.DispatcherType;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.core.annotation.Order;
import org.springframework.security.authentication.ProviderManager;
import org.springframework.security.authentication.dao.DaoAuthenticationProvider;
import org.springframework.security.config.Customizer;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configurers.AbstractHttpConfigurer;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.core.userdetails.User;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.security.provisioning.InMemoryUserDetailsManager;
import org.springframework.security.web.SecurityFilterChain;

@Configuration
public class SecurityConfig {

	/** Calls from the other services, with their own credentials. A user token is not accepted here. */
	@Bean
	@Order(1)
	SecurityFilterChain internalApi(HttpSecurity http, SecurityErrorHandler errors,
			@Value("${bookgo.internal-api.user}") String user,
			@Value("${bookgo.internal-api.password}") String password) {
		// {noop}: the password is a long random secret from the environment, so it needs no slow hash.
		var service = User.withUsername(user).password("{noop}" + password).roles("SERVICE").build();
		return http.securityMatcher("/internal/**")
			.authenticationManager(
					new ProviderManager(new DaoAuthenticationProvider(new InMemoryUserDetailsManager(service))))
			.authorizeHttpRequests((requests) -> requests.anyRequest().hasRole("SERVICE"))
			.httpBasic((basic) -> basic.authenticationEntryPoint(errors))
			.exceptionHandling((handling) -> handling.authenticationEntryPoint(errors).accessDeniedHandler(errors))
			.sessionManagement((session) -> session.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
			.csrf(AbstractHttpConfigurer::disable)
			.build();
	}

	@Bean
	@Order(2)
	SecurityFilterChain publicApi(HttpSecurity http, SecurityErrorHandler errors) {
		return http
			.authorizeHttpRequests((requests) -> requests.dispatcherTypeMatchers(DispatcherType.ERROR)
				.permitAll()
				.requestMatchers("/api/v1/auth/register", "/api/v1/auth/login")
				.permitAll()
				.requestMatchers("/actuator/health", "/v3/api-docs/**", "/swagger-ui/**", "/swagger-ui.html")
				.permitAll()
				.requestMatchers("/api/v1/admin/**")
				.hasRole("ADMIN")
				.requestMatchers("/api/v1/drivers/apply")
				.hasRole("MEMBER")
				.requestMatchers("/api/v1/drivers/availability")
				.hasRole("DRIVER")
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

	@Bean
	PasswordEncoder passwordEncoder() {
		return new BCryptPasswordEncoder();
	}

}
