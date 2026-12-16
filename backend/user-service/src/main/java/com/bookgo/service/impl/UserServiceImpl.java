package com.bookgo.service.impl;

import java.util.UUID;

import com.bookgo.dto.InternalUserDto;
import com.bookgo.dto.RegisterRequest;
import com.bookgo.dto.UpdateProfileRequest;
import com.bookgo.dto.UserDto;
import com.bookgo.entity.Role;
import com.bookgo.entity.User;
import com.bookgo.exception.BusinessException;
import com.bookgo.mapper.UserMapper;
import com.bookgo.repository.UserRepository;
import com.bookgo.service.IUserService;
import org.hibernate.exception.ConstraintViolationException;

import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.http.HttpStatus;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class UserServiceImpl implements IUserService {

	private final UserRepository users;

	private final UserMapper mapper;

	private final PasswordEncoder passwordEncoder;

	public UserServiceImpl(UserRepository users, UserMapper mapper, PasswordEncoder passwordEncoder) {
		this.users = users;
		this.mapper = mapper;
		this.passwordEncoder = passwordEncoder;
	}

	@Override
	@Transactional
	public UserDto register(RegisterRequest request) {
		return this.mapper.toDto(create(request, Role.MEMBER));
	}

	@Override
	@Transactional
	public boolean createFirstAdmin(RegisterRequest request) {
		if (this.users.existsByRolesContaining(Role.ADMIN)) {
			return false;
		}
		create(request, Role.ADMIN);
		return true;
	}

	@Override
	@Transactional(readOnly = true)
	public UserDto getProfile(UUID userId) {
		return this.mapper.toDto(findActive(userId));
	}

	@Override
	@Transactional
	public UserDto updateProfile(UUID userId, UpdateProfileRequest request) {
		User user = findActive(userId);
		user.updateProfile(request.fullName(), request.email(), request.phone());
		return this.mapper.toDto(save(user));
	}

	@Override
	@Transactional(readOnly = true)
	public InternalUserDto getInternalUser(UUID userId) {
		return this.users.findById(userId)
			.map(this.mapper::toInternalDto)
			.orElseThrow(() -> new BusinessException(HttpStatus.NOT_FOUND, "NOT_FOUND", "Ressource introuvable."));
	}

	private User create(RegisterRequest request, Role role) {
		return save(new User(request.fullName(), request.email(), request.phone(),
				this.passwordEncoder.encode(request.password()), role));
	}

	/** The token stays valid for hours, so the account is read again for each operation. */
	private User findActive(UUID userId) {
		User user = this.users.findById(userId)
			.orElseThrow(() -> new BusinessException(HttpStatus.UNAUTHORIZED, "UNAUTHENTICATED",
					"Votre session a expiré. Reconnectez-vous."));
		if (!user.isActive()) {
			throw AccountErrors.inactive("Ce compte est suspendu.");
		}
		return user;
	}

	/** The unique constraint decides, so two simultaneous requests cannot use the same email. */
	private User save(User user) {
		try {
			return this.users.saveAndFlush(user);
		}
		catch (DataIntegrityViolationException ex) {
			if (ex.getCause() instanceof ConstraintViolationException violation
					&& "users_email_key".equals(violation.getConstraintName())) {
				throw new BusinessException(HttpStatus.CONFLICT, "EMAIL_ALREADY_EXISTS",
						"Cette adresse email est déjà utilisée.");
			}
			throw ex;
		}
	}

}
