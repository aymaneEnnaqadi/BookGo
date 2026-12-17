package com.bookgo.service.impl;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.SecureRandom;
import java.time.Instant;
import java.util.Optional;
import java.util.UUID;

import com.bookgo.dto.CodeDto;
import com.bookgo.entity.CodeOperation;
import com.bookgo.entity.Delivery;
import com.bookgo.entity.DeliveryStatus;
import com.bookgo.entity.VerificationCode;
import com.bookgo.exception.BusinessException;
import com.bookgo.repository.DeliveryRepository;
import com.bookgo.repository.VerificationCodeRepository;
import com.bookgo.service.ICodeService;

import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.http.HttpStatus;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.security.crypto.encrypt.TextEncryptor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.annotation.Transactional;

/** A code is never logged, and is in clear text only in the answer to the member who shows it. */
@Service
public class CodeServiceImpl implements ICodeService {

	private final VerificationCodeRepository codes;

	private final DeliveryRepository deliveries;

	private final TextEncryptor encryptor;

	private final SecureRandom random = new SecureRandom();

	// Spring Cloud has a TextEncryptor too, for the configuration.
	public CodeServiceImpl(VerificationCodeRepository codes, DeliveryRepository deliveries,
			@Qualifier("codeEncryptor") TextEncryptor encryptor) {
		this.codes = codes;
		this.deliveries = deliveries;
		this.encryptor = encryptor;
	}

	@Override
	@Transactional(propagation = Propagation.MANDATORY)
	public void createCodes(Delivery delivery) {
		String pickup = draw();
		String handover = draw();
		while (handover.equals(pickup)) { // Otherwise the first code would also prove the second handover.
			handover = draw();
		}
		save(delivery.getId(), delivery.getSenderId(), CodeOperation.PICKUP, pickup);
		save(delivery.getId(), delivery.getRecipientId(), CodeOperation.DELIVERY, handover);
	}

	@Override
	@Transactional(readOnly = true)
	public CodeDto getCode(UUID userId, UUID deliveryId, CodeOperation operation) {
		Delivery delivery = this.deliveries.findById(deliveryId)
			.filter((found) -> found.hasParticipant(userId))
			.orElseThrow(() -> new BusinessException(HttpStatus.NOT_FOUND, "NOT_FOUND",
					"Cette livraison est introuvable."));
		UUID holder = (operation == CodeOperation.PICKUP) ? delivery.getSenderId() : delivery.getRecipientId();
		if (!holder.equals(userId)) {
			throw new AccessDeniedException("Not the holder of this code");
		}
		VerificationCode code = this.codes.findByDeliveryIdAndOperation(deliveryId, operation)
			.orElseThrow(() -> conflict("INVALID_DELIVERY_STATE",
					"Le code sera disponible quand un livreur aura accepté la mission."));
		if (code.isUsed()) {
			throw conflict("CODE_ALREADY_USED", "Ce code a déjà servi.");
		}
		if (delivery.getStatus() == DeliveryStatus.FAILED) {
			throw conflict("INVALID_DELIVERY_STATE", "Cette livraison est terminée. Son code n'est plus valable.");
		}
		if (code.isBlocked()) {
			throw blocked("Ce code est bloqué après cinq essais incorrects du livreur.");
		}
		return new CodeDto(operation, this.encryptor.decrypt(code.getCodeCiphertext()));
	}

	@Override
	@Transactional(propagation = Propagation.MANDATORY)
	public Optional<BusinessException> verify(Delivery delivery, CodeOperation operation, String code) {
		VerificationCode expected = this.codes.findByDeliveryIdAndOperation(delivery.getId(), operation).orElseThrow();
		if (expected.isUsed()) {
			return Optional.of(conflict("CODE_ALREADY_USED", "Ce code a déjà servi."));
		}
		DeliveryStatus required = (operation == CodeOperation.PICKUP) ? DeliveryStatus.ASSIGNED
				: DeliveryStatus.IN_TRANSIT;
		if (delivery.getStatus() != required) {
			return Optional
				.of(conflict("INVALID_DELIVERY_STATE", "Cette étape n'est pas possible maintenant pour cette mission."));
		}
		if (!expected.isBlocked()) {
			if (isSame(this.encryptor.decrypt(expected.getCodeCiphertext()), code)) {
				expected.use(Instant.now());
				return Optional.empty();
			}
			expected.recordFailedAttempt(Instant.now());
		}
		if (expected.isBlocked()) {
			return Optional.of(blocked("Les cinq essais sont épuisés. Ce code est bloqué."));
		}
		int remaining = expected.getRemainingAttempts();
		return Optional.of(new BusinessException(HttpStatus.BAD_REQUEST, "INVALID_CODE",
				"Code incorrect. Il vous reste %d %s.".formatted(remaining, (remaining == 1) ? "essai" : "essais")));
	}

	/** Takes the same time for every wrong code, so that the time says nothing about the right one. */
	private static boolean isSame(String expected, String code) {
		return MessageDigest.isEqual(expected.getBytes(StandardCharsets.UTF_8), code.getBytes(StandardCharsets.UTF_8));
	}

	private void save(UUID deliveryId, UUID holderId, CodeOperation operation, String code) {
		this.codes.save(new VerificationCode(deliveryId, holderId, operation, this.encryptor.encrypt(code)));
	}

	private String draw() {
		return "%06d".formatted(this.random.nextInt(1_000_000));
	}

	private static BusinessException blocked(String message) {
		return new BusinessException(HttpStatus.TOO_MANY_REQUESTS, "CODE_ATTEMPTS_EXCEEDED", message);
	}

	private static BusinessException conflict(String code, String message) {
		return new BusinessException(HttpStatus.CONFLICT, code, message);
	}

}
