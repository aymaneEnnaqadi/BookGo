package com.bookgo.client;

import java.net.http.HttpClient;
import java.time.Duration;
import java.util.function.Supplier;

import com.bookgo.dto.ErrorDto;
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

/** Calls to /internal/** of the other services, found through Eureka. */
@Component
class InternalApi {

	private static final Logger log = LoggerFactory.getLogger(InternalApi.class);

	private final DeferringLoadBalancerInterceptor loadBalancer;

	private final String user;

	private final String password;

	InternalApi(DeferringLoadBalancerInterceptor loadBalancer, @Value("${bookgo.internal-api.user}") String user,
			@Value("${bookgo.internal-api.password}") String password) {
		this.loadBalancer = loadBalancer;
		this.user = user;
		this.password = password;
	}

	// The load balancer is added here, not on a shared RestClient.Builder bean: the Eureka client could pick that one up.
	RestClient clientOf(String service) {
		var requests = new JdkClientHttpRequestFactory(
				HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(2)).build());
		requests.setReadTimeout(Duration.ofSeconds(5));
		return RestClient.builder()
			.baseUrl("http://" + service)
			.requestFactory(requests)
			.requestInterceptor(this.loadBalancer)
			.defaultHeaders((headers) -> headers.setBasicAuth(this.user, this.password))
			.build();
	}

	/**
	 * A refusal of the other service keeps its status, its code and its message. Anything else means that the service
	 * did not really answer, and gives a 503.
	 */
	static <T> T call(String service, Supplier<T> request) {
		try {
			return request.get();
		}
		catch (HttpClientErrorException.BadRequest | HttpClientErrorException.Forbidden
				| HttpClientErrorException.NotFound | HttpClientErrorException.Conflict ex) {
			ErrorDto error = readError(ex);
			if (error != null && error.code() != null) {
				throw new BusinessException(HttpStatus.valueOf(ex.getStatusCode().value()), error.code(),
						error.message());
			}
			throw unavailable(service, ex);
		}
		catch (RuntimeException ex) { // Stopped, too slow, not registered, or it refused our credentials.
			throw unavailable(service, ex);
		}
	}

	/** Null when the body is not ours, for example the page of a proxy. */
	private static ErrorDto readError(HttpClientErrorException ex) {
		try {
			return ex.getResponseBodyAs(ErrorDto.class);
		}
		catch (RuntimeException unreadable) {
			return null;
		}
	}

	private static BusinessException unavailable(String service, RuntimeException cause) {
		log.warn("{} did not answer: {}", service, cause.toString());
		return new BusinessException(HttpStatus.SERVICE_UNAVAILABLE, "SERVICE_UNAVAILABLE",
				"Le service est temporairement indisponible. Réessayez dans un instant.");
	}

}
