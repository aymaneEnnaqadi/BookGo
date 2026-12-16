package com.bookgo.client;

import java.net.http.HttpClient;
import java.time.Duration;
import java.util.Optional;
import java.util.UUID;

import com.bookgo.dto.InternalUserDto;
import com.bookgo.exception.BusinessException;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.cloud.client.loadbalancer.DeferringLoadBalancerInterceptor;
import org.springframework.http.HttpStatus;
import org.springframework.http.client.JdkClientHttpRequestFactory;
import org.springframework.stereotype.Component;
import org.springframework.web.client.HttpClientErrorException;
import org.springframework.web.client.RestClient;

/** Calls the internal API of user-service, found through Eureka. */
@Component
public class UserClient {

	private static final Logger log = LoggerFactory.getLogger(UserClient.class);

	private final RestClient http;

	// The load balancer is added here, not on a shared RestClient.Builder bean: the Eureka client could pick that one up.
	public UserClient(DeferringLoadBalancerInterceptor loadBalancer, @Value("${bookgo.internal-api.user}") String user,
			@Value("${bookgo.internal-api.password}") String password) {
		var requests = new JdkClientHttpRequestFactory(
				HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(2)).build());
		requests.setReadTimeout(Duration.ofSeconds(5));
		this.http = RestClient.builder()
			.baseUrl("http://user-service")
			.requestFactory(requests)
			.requestInterceptor(loadBalancer)
			.defaultHeaders((headers) -> headers.setBasicAuth(user, password))
			.build();
	}

	/** The token stays valid for hours, so the state of the account is asked before each change. */
	public InternalUserDto getActiveUser(UUID id) {
		InternalUserDto user = findUser(id).orElseThrow(() -> new BusinessException(HttpStatus.UNAUTHORIZED,
				"UNAUTHENTICATED", "Votre session a expiré. Reconnectez-vous."));
		if (!user.active()) {
			throw new BusinessException(HttpStatus.FORBIDDEN, "ACCOUNT_INACTIVE", "Ce compte est suspendu.");
		}
		return user;
	}

	/** Empty when the account does not exist. */
	private Optional<InternalUserDto> findUser(UUID id) {
		try {
			return Optional
				.ofNullable(this.http.get().uri("/internal/users/{id}", id).retrieve().body(InternalUserDto.class));
		}
		catch (HttpClientErrorException.NotFound ex) {
			return Optional.empty();
		}
		catch (RuntimeException ex) { // Stopped, too slow, not registered, or it refused our credentials.
			log.error("user-service did not answer", ex);
			throw new BusinessException(HttpStatus.SERVICE_UNAVAILABLE, "SERVICE_UNAVAILABLE",
					"Le service est temporairement indisponible. Réessayez dans un instant.");
		}
	}

}
