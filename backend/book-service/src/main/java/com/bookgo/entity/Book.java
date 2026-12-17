package com.bookgo.entity;

import java.time.Instant;
import java.util.UUID;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import org.hibernate.annotations.CreationTimestamp;
import org.hibernate.annotations.UpdateTimestamp;

/** One physical copy of a book. */
@Entity
@Table(name = "books")
public class Book {

	@Id
	@GeneratedValue(strategy = GenerationType.UUID)
	private UUID id;

	@Column(updatable = false)
	private UUID ownerId;

	private String ownerName;

	private String title;

	private String author;

	@Enumerated(EnumType.STRING)
	private BookCategory category;

	@Column(columnDefinition = "text")
	private String description;

	@Enumerated(EnumType.STRING)
	private BookCondition condition;

	private String coverPath;

	@Enumerated(EnumType.STRING)
	private BookStatus status = BookStatus.AVAILABLE;

	@CreationTimestamp
	@Column(updatable = false)
	private Instant createdAt;

	@UpdateTimestamp
	private Instant updatedAt;

	protected Book() {
	}

	public Book(UUID ownerId, String ownerName) {
		this.ownerId = ownerId;
		this.ownerName = ownerName;
	}

	public void describe(String title, String author, BookCategory category, String description,
			BookCondition condition) {
		this.title = title;
		this.author = author;
		this.category = category;
		this.description = description;
		this.condition = condition;
	}

	public void changeCover(String coverPath) {
		this.coverPath = coverPath;
	}

	/** For the borrower whose request was accepted. */
	public void reserve() {
		this.status = BookStatus.RESERVED;
	}

	/** The borrower has received it. */
	public void lend() {
		this.status = BookStatus.BORROWED;
	}

	public void release() {
		this.status = BookStatus.AVAILABLE;
	}

	public void withdraw() {
		this.status = BookStatus.UNAVAILABLE;
	}

	public boolean isOwnedBy(UUID userId) {
		return this.ownerId.equals(userId);
	}

	public boolean isWithdrawn() {
		return this.status == BookStatus.UNAVAILABLE;
	}

	public UUID getId() {
		return this.id;
	}

	public UUID getOwnerId() {
		return this.ownerId;
	}

	public String getOwnerName() {
		return this.ownerName;
	}

	public String getTitle() {
		return this.title;
	}

	public String getAuthor() {
		return this.author;
	}

	public BookCategory getCategory() {
		return this.category;
	}

	public String getDescription() {
		return this.description;
	}

	public BookCondition getCondition() {
		return this.condition;
	}

	public String getCoverPath() {
		return this.coverPath;
	}

	public BookStatus getStatus() {
		return this.status;
	}

}
