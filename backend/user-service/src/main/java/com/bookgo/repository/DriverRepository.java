package com.bookgo.repository;

import java.util.Optional;
import java.util.UUID;

import com.bookgo.entity.Driver;
import jakarta.persistence.LockModeType;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;

public interface DriverRepository extends JpaRepository<Driver, UUID> {

	@Query("select d from Driver d join fetch d.user where d.id = :id")
	Optional<Driver> findWithUser(UUID id);

	@Query("select d from Driver d join fetch d.user where d.user.id = :userId")
	Optional<Driver> findByUser(UUID userId);

	/** Locked until the end of the transaction, so the changes of one profile follow each other. */
	@Lock(LockModeType.PESSIMISTIC_WRITE)
	@Query("select d from Driver d where d.id = :id")
	Optional<Driver> findForUpdate(UUID id);

	@Lock(LockModeType.PESSIMISTIC_WRITE)
	@Query("select d from Driver d where d.user.id = :userId")
	Optional<Driver> findByUserForUpdate(UUID userId);

}
