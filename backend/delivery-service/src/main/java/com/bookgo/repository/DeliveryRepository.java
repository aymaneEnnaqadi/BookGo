package com.bookgo.repository;

import java.time.Instant;
import java.util.Collection;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import com.bookgo.entity.Delivery;
import com.bookgo.entity.DeliveryStatus;
import com.bookgo.entity.DeliveryType;
import jakarta.persistence.LockModeType;

import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;

public interface DeliveryRepository extends JpaRepository<Delivery, UUID> {

	/** The oldest first, without the deliveries of the driver's own books and loans. */
	@Query("""
			select d from Delivery d
			where d.status = PENDING and d.senderId <> :userId and d.recipientId <> :userId
			order by d.createdAt, d.id""")
	Page<Delivery> findAvailable(UUID userId, Pageable pageable);

	@Query("""
			select d from Delivery d
			where (d.senderId = :userId or d.recipientId = :userId) and d.status in :statuses
			order by d.createdAt desc, d.id""")
	Page<Delivery> searchByParticipant(UUID userId, Collection<DeliveryStatus> statuses, Pageable pageable);

	@Query("""
			select d from Delivery d
			where d.driverId = :driverId and d.status in :statuses
			order by d.assignedAt desc, d.id""")
	Page<Delivery> searchByDriver(UUID driverId, Collection<DeliveryStatus> statuses, Pageable pageable);

	List<Delivery> findByBorrowingId(UUID borrowingId);

	List<Delivery> findByBorrowingIdIn(Collection<UUID> borrowingIds);

	/** Every delivery, the newest first, for an administrator. */
	@Query("""
			select d from Delivery d where d.status in :statuses and d.type in :types
			order by d.createdAt desc, d.id""")
	Page<Delivery> searchAll(Collection<DeliveryStatus> statuses, Collection<DeliveryType> types, Pageable pageable);

	/** Returns 1 for the first driver, and 0 for all the others: the database decides. */
	@Modifying(clearAutomatically = true)
	@Query("""
			update Delivery d
			set d.status = ASSIGNED, d.driverId = :driverId, d.driverName = :driverName, d.assignedAt = :now,
			d.updatedAt = :now
			where d.id = :id and d.status = PENDING""")
	int assign(UUID id, UUID driverId, String driverName, Instant now);

	/** The steps of one delivery run one after the other, so each sees what the previous one left. */
	@Lock(LockModeType.PESSIMISTIC_WRITE)
	@Query("select d from Delivery d where d.id = :id")
	Optional<Delivery> findForUpdate(UUID id);

}
