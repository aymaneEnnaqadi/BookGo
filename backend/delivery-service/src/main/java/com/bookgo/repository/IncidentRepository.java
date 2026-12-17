package com.bookgo.repository;

import java.util.Collection;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import com.bookgo.entity.Incident;
import com.bookgo.entity.IncidentStatus;
import jakarta.persistence.LockModeType;

import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;

public interface IncidentRepository extends JpaRepository<Incident, UUID> {

	/** The newest first. A null borrowingId matches everything. */
	@Query("""
			select i from Incident i
			where i.reporterId = :reporterId and (:borrowingId is null or i.borrowingId = :borrowingId)
			order by i.createdAt desc, i.id""")
	Page<Incident> searchByReporter(UUID reporterId, UUID borrowingId, Pageable pageable);

	/** The open reports first, then the newest. */
	@Query("""
			select i from Incident i where i.status in :statuses
			order by case when i.status = OPEN then 0 else 1 end, i.createdAt desc, i.id""")
	Page<Incident> searchAll(Collection<IncidentStatus> statuses, Pageable pageable);

	/** Two administrators answering at the same time: the second one sees the first answer. */
	@Lock(LockModeType.PESSIMISTIC_WRITE)
	@Query("select i from Incident i where i.id = :id")
	Optional<Incident> findForUpdate(UUID id);

	@Query("select i from Incident i where i.reporterId = :reporterId and i.borrowingId = :borrowingId and i.status = OPEN")
	List<Incident> findOpen(UUID reporterId, UUID borrowingId);

}
