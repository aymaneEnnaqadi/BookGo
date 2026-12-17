package com.bookgo.repository;

import java.util.List;
import java.util.UUID;

import com.bookgo.entity.Incident;

import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;

public interface IncidentRepository extends JpaRepository<Incident, UUID> {

	/** The newest first. A null borrowingId matches everything. */
	@Query("""
			select i from Incident i
			where i.reporterId = :reporterId and (:borrowingId is null or i.borrowingId = :borrowingId)
			order by i.createdAt desc, i.id""")
	Page<Incident> searchByReporter(UUID reporterId, UUID borrowingId, Pageable pageable);

	@Query("select i from Incident i where i.reporterId = :reporterId and i.borrowingId = :borrowingId and i.status = OPEN")
	List<Incident> findOpen(UUID reporterId, UUID borrowingId);

}
