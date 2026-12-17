package com.bookgo.repository;

import java.util.Collection;
import java.util.Optional;
import java.util.UUID;

import com.bookgo.entity.Borrowing;
import com.bookgo.entity.BorrowingStatus;

import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;

public interface BorrowingRepository extends JpaRepository<Borrowing, UUID> {

	/**
	 * With the books. A null ownerId or borrowerId matches nothing, a null bookId matches everything. The requests to
	 * answer come first when only the owner is given.
	 */
	@Query("""
			select b from Borrowing b join fetch b.book
			where (b.ownerId = :ownerId or b.borrowerId = :borrowerId)
			and b.status in :statuses and (:bookId is null or b.book.id = :bookId)
			order by case when :borrowerId is null and b.status = PENDING then 0 else 1 end, b.createdAt desc, b.id""")
	Page<Borrowing> search(UUID ownerId, UUID borrowerId, Collection<BorrowingStatus> statuses, UUID bookId,
			Pageable pageable);

	/** Every borrowing with its book, the newest first. */
	@Query(value = """
			select b from Borrowing b join fetch b.book
			where b.status in :statuses
			order by b.createdAt desc, b.id""",
			countQuery = "select count(b) from Borrowing b where b.status in :statuses")
	Page<Borrowing> searchAll(Collection<BorrowingStatus> statuses, Pageable pageable);

	@Query("select b.book.id from Borrowing b where b.id = :id")
	Optional<UUID> findBookId(UUID id);

	@Query("select b from Borrowing b where b.book.id = :bookId and b.borrowerId = :borrowerId and b.status = PENDING")
	Optional<Borrowing> findPendingRequest(UUID bookId, UUID borrowerId);

	@Query("select count(b) > 0 from Borrowing b where b.book.id = :bookId and b.borrowerId = :borrowerId")
	boolean hasRequested(UUID bookId, UUID borrowerId);

	@Modifying
	@Query("""
			update Borrowing b set b.status = REJECTED, b.updatedAt = instant
			where b.book.id = :bookId and b.status = PENDING""")
	void rejectPendingRequests(UUID bookId);

}
