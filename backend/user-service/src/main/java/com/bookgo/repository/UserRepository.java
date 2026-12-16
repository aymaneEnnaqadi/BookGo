package com.bookgo.repository;

import java.util.Optional;
import java.util.UUID;

import com.bookgo.entity.Role;
import com.bookgo.entity.User;

import org.springframework.data.jpa.repository.JpaRepository;

public interface UserRepository extends JpaRepository<User, UUID> {

	Optional<User> findByEmail(String email);

	boolean existsByRolesContaining(Role role);

}
