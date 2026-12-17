package com.bookgo.repository;

import java.util.Optional;
import java.util.UUID;

import com.bookgo.entity.CodeOperation;
import com.bookgo.entity.VerificationCode;

import org.springframework.data.jpa.repository.JpaRepository;

public interface VerificationCodeRepository extends JpaRepository<VerificationCode, UUID> {

	Optional<VerificationCode> findByDeliveryIdAndOperation(UUID deliveryId, CodeOperation operation);

}
