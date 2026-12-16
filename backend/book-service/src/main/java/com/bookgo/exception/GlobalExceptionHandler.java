package com.bookgo.exception;

import java.util.List;
import java.util.UUID;

import com.bookgo.dto.ErrorDto;
import com.bookgo.dto.ErrorDto.FieldErrorDto;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.HttpStatusCode;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.security.core.AuthenticationException;
import org.springframework.web.bind.MethodArgumentNotValidException;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;
import org.springframework.web.context.request.WebRequest;
import org.springframework.web.multipart.MaxUploadSizeExceededException;
import org.springframework.web.servlet.mvc.method.annotation.ResponseEntityExceptionHandler;

/** Turns every error into an {@link ErrorDto}. The traceId is logged, to find the cause of a reported error. */
@RestControllerAdvice
public class GlobalExceptionHandler extends ResponseEntityExceptionHandler {

	private static final Logger log = LoggerFactory.getLogger(GlobalExceptionHandler.class);

	@ExceptionHandler(BusinessException.class)
	ResponseEntity<Object> handleBusiness(BusinessException ex) {
		return respond(ex, ex.getStatus(), new HttpHeaders(), ex.getCode(), ex.getMessage(), List.of());
	}

	@ExceptionHandler(AuthenticationException.class)
	ResponseEntity<Object> handleUnauthenticated(AuthenticationException ex) {
		return respond(ex, HttpStatus.UNAUTHORIZED, new HttpHeaders(), "UNAUTHENTICATED",
				"Votre session a expiré. Reconnectez-vous.", List.of());
	}

	@ExceptionHandler(AccessDeniedException.class)
	ResponseEntity<Object> handleAccessDenied(AccessDeniedException ex) {
		return respond(ex, HttpStatus.FORBIDDEN, new HttpHeaders(), "ACCESS_DENIED",
				"Vous n'avez pas accès à cette ressource.", List.of());
	}

	@ExceptionHandler(Exception.class)
	ResponseEntity<Object> handleUnexpected(Exception ex) {
		return respond(ex, HttpStatus.INTERNAL_SERVER_ERROR, new HttpHeaders());
	}

	@Override
	protected ResponseEntity<Object> handleMethodArgumentNotValid(MethodArgumentNotValidException ex,
			HttpHeaders headers, HttpStatusCode status, WebRequest request) {
		List<FieldErrorDto> fieldErrors = ex.getBindingResult()
			.getFieldErrors()
			.stream()
			.map((error) -> new FieldErrorDto(error.getField(), error.getDefaultMessage()))
			.toList();
		return respond(ex, status, headers, "VALIDATION_ERROR", "Certains champs sont invalides.", fieldErrors);
	}

	/** Only the covers are files. Spring refuses the biggest ones before they reach the controller. */
	@Override
	protected ResponseEntity<Object> handleMaxUploadSizeExceededException(MaxUploadSizeExceededException ex,
			HttpHeaders headers, HttpStatusCode status, WebRequest request) {
		return handleBusiness(new InvalidCoverException());
	}

	/** Every other error raised by Spring MVC ends here. */
	@Override
	protected ResponseEntity<Object> handleExceptionInternal(Exception ex, Object body, HttpHeaders headers,
			HttpStatusCode status, WebRequest request) {
		return respond(ex, status, headers);
	}

	private ResponseEntity<Object> respond(Exception ex, HttpStatusCode status, HttpHeaders headers) {
		if (status.is5xxServerError()) {
			return respond(ex, status, headers, "INTERNAL_ERROR", "Une erreur interne est survenue. Réessayez plus tard.",
					List.of());
		}
		if (status.value() == HttpStatus.NOT_FOUND.value()) {
			return respond(ex, status, headers, "NOT_FOUND", "Ressource introuvable.", List.of());
		}
		return respond(ex, status, headers, "INVALID_REQUEST", "La requête est invalide.", List.of());
	}

	private ResponseEntity<Object> respond(Exception ex, HttpStatusCode status, HttpHeaders headers, String code,
			String message, List<FieldErrorDto> fieldErrors) {
		String traceId = UUID.randomUUID().toString();
		if (status.is5xxServerError()) {
			log.error("{} {} traceId={}", status.value(), code, traceId, ex);
		}
		else {
			log.info("{} {} traceId={}", status.value(), code, traceId);
		}
		return ResponseEntity.status(status).headers(headers).body(new ErrorDto(code, message, fieldErrors, traceId));
	}

}
