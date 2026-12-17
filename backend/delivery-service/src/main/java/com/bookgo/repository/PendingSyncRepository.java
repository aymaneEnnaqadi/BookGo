package com.bookgo.repository;

import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import com.bookgo.entity.PendingSync;
import jakarta.persistence.LockModeType;

import org.springframework.data.domain.Limit;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;

public interface PendingSyncRepository extends JpaRepository<PendingSync, UUID> {

	/** The oldest first: book-service must receive the events of a delivery in order. */
	@Query("select s from PendingSync s where s.deliveryId = :deliveryId and s.status = PENDING order by s.createdAt")
	List<PendingSync> findWaiting(UUID deliveryId);

	/** Deliveries with something to send now. A delivery waits while one of its events waits for its next try. */
	@Query("""
			select s.deliveryId from PendingSync s
			where s.status = PENDING
			group by s.deliveryId having max(s.nextRetryAt) <= :now
			order by min(s.createdAt)""")
	List<UUID> findDueDeliveries(Instant now, Limit limit);

	@Lock(LockModeType.PESSIMISTIC_WRITE)
	@Query("select s from PendingSync s where s.id = :id")
	Optional<PendingSync> findForUpdate(UUID id);

}
