package com.bookgo.repository;

import java.util.Collection;
import java.util.List;
import java.util.UUID;

import com.bookgo.entity.Payment;

import org.springframework.data.jpa.repository.JpaRepository;

public interface PaymentRepository extends JpaRepository<Payment, UUID> {

	/** Every delivery has one, created with it. */
	Payment findByDeliveryId(UUID deliveryId);

	List<Payment> findByDeliveryIdIn(Collection<UUID> deliveryIds);

}
