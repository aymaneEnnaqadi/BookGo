package com.bookgo.repository;

import java.util.Collection;
import java.util.Optional;
import java.util.UUID;

import com.bookgo.entity.Book;
import com.bookgo.entity.BookCategory;
import com.bookgo.entity.BookStatus;
import jakarta.persistence.LockModeType;

import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;

public interface BookRepository extends JpaRepository<Book, UUID> {

	/** The pattern is in lower case, with \ before the characters that LIKE would interpret. */
	@Query("""
			select b from Book b
			where b.status = :status and b.category in :categories
			and (lower(b.title) like :pattern escape '\\' or lower(b.author) like :pattern escape '\\')
			order by b.createdAt desc, b.id""")
	Page<Book> search(BookStatus status, Collection<BookCategory> categories, String pattern, Pageable pageable);

	@Query("""
			select b from Book b
			where b.ownerId = :ownerId and b.category in :categories
			and (lower(b.title) like :pattern escape '\\' or lower(b.author) like :pattern escape '\\')
			order by b.createdAt desc, b.id""")
	Page<Book> searchOwned(UUID ownerId, Collection<BookCategory> categories, String pattern, Pageable pageable);

	/** Locks the book until the end of the transaction, so that its status cannot change meanwhile. */
	@Lock(LockModeType.PESSIMISTIC_WRITE)
	@Query("select b from Book b where b.id = :id")
	Optional<Book> findForUpdate(UUID id);

	@Modifying
	@Query("update Book b set b.ownerName = :name where b.ownerId = :ownerId and b.ownerName <> :name")
	void renameOwner(UUID ownerId, String name);

}
