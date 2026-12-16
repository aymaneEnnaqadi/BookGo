package com.bookgo.gateway;

import java.io.IOException;
import java.util.List;
import java.util.UUID;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import reactor.core.publisher.Mono;
import tools.jackson.databind.json.JsonMapper;

import org.springframework.core.annotation.Order;
import org.springframework.http.HttpStatus;
import org.springframework.http.HttpStatusCode;
import org.springframework.http.MediaType;
import org.springframework.http.server.reactive.ServerHttpResponse;
import org.springframework.stereotype.Component;
import org.springframework.web.server.ResponseStatusException;
import org.springframework.web.server.ServerWebExchange;
import org.springframework.web.server.WebExceptionHandler;

/**
 * Answers in the common format when the gateway itself fails: refused token, unknown route, or service that
 * cannot be reached.
 * Errors returned by a service go through unchanged.
 */
@Component
@Order(-2) // Before the default handler of Spring Boot, which is at -1.
public class GatewayErrorHandler implements WebExceptionHandler {

	private static final Logger log = LoggerFactory.getLogger(GatewayErrorHandler.class);

	private final JsonMapper jsonMapper;

	public GatewayErrorHandler(JsonMapper jsonMapper) {
		this.jsonMapper = jsonMapper;
	}

	@Override
	public Mono<Void> handle(ServerWebExchange exchange, Throwable ex) {
		ServerHttpResponse response = exchange.getResponse();
		if (response.isCommitted()) {
			return Mono.error(ex);
		}
		HttpStatusCode status = statusOf(ex);
		ErrorDto error = errorOf(status);
		if (status.is5xxServerError()) {
			log.error("{} {} traceId={}", status.value(), error.code(), error.traceId(), ex);
		}
		else {
			log.info("{} {} traceId={}", status.value(), error.code(), error.traceId());
		}
		response.setStatusCode(status);
		response.getHeaders().setContentType(MediaType.APPLICATION_JSON);
		return response.writeWith(
				Mono.fromSupplier(() -> response.bufferFactory().wrap(this.jsonMapper.writeValueAsBytes(error))));
	}

	private HttpStatusCode statusOf(Throwable ex) {
		if (ex instanceof IOException) {
			return HttpStatus.SERVICE_UNAVAILABLE; // The service refused or dropped the connection.
		}
		if (ex instanceof ResponseStatusException statusException) {
			return (statusException.getStatusCode().value() == HttpStatus.GATEWAY_TIMEOUT.value())
					? HttpStatus.SERVICE_UNAVAILABLE : statusException.getStatusCode();
		}
		return HttpStatus.INTERNAL_SERVER_ERROR;
	}

	private ErrorDto errorOf(HttpStatusCode status) {
		String traceId = UUID.randomUUID().toString();
		return switch (status.value()) {
			case 401 -> new ErrorDto("UNAUTHENTICATED", "Votre session a expiré. Reconnectez-vous.", List.of(), traceId);
			case 403 -> new ErrorDto("ACCESS_DENIED", "Vous n'avez pas accès à cette ressource.", List.of(), traceId);
			case 404 -> new ErrorDto("NOT_FOUND", "Ressource introuvable.", List.of(), traceId);
			case 503 -> new ErrorDto("SERVICE_UNAVAILABLE",
					"Ce service est momentanément indisponible. Réessayez plus tard.", List.of(), traceId);
			default -> status.is5xxServerError()
					? new ErrorDto("INTERNAL_ERROR", "Une erreur interne est survenue. Réessayez plus tard.", List.of(),
							traceId)
					: new ErrorDto("INVALID_REQUEST", "La requête est invalide.", List.of(), traceId);
		};
	}

}
