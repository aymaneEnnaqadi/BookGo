package com.bookgo.service.impl;

import java.util.EnumSet;
import java.util.Set;
import java.util.UUID;

import com.bookgo.dto.InternalUserDto;
import com.bookgo.dto.PageDto;
import com.bookgo.dto.RegisterRequest;
import com.bookgo.dto.UpdateProfileRequest;
import com.bookgo.dto.UserDto;
import com.bookgo.entity.Role;
import com.bookgo.entity.User;
import com.bookgo.entity.UserStatus;
import com.bookgo.exception.BusinessException;
import com.bookgo.mapper.UserMapper;
import com.bookgo.repository.UserRepository;
import com.bookgo.service.IUserService;

import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Sort;
import org.springframework.http.HttpStatus;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class UserServiceImpl implements IUserService {

	private final UserRepository users;

	private final UserMapper mapper;

	private final PasswordEncoder passwordEncoder;

	private final AccountReader accounts;

	public UserServiceImpl(UserRepository users, UserMapper mapper, PasswordEncoder passwordEncoder,
			AccountReader accounts) {
		this.users = users;
		this.mapper = mapper;
		this.passwordEncoder = passwordEncoder;
		this.accounts = accounts;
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
		return this.mapper.toDto(this.accounts.findActive(userId));
	}

	@Override
	@Transactional
	public UserDto updateProfile(UUID userId, UpdateProfileRequest request) {
		User user = this.accounts.findActive(userId);
		user.updateProfile(request.fullName(), request.email(), request.phone());
		return this.mapper.toDto(save(user));
	}

	@Override
	@Transactional(readOnly = true)
	public InternalUserDto getInternalUser(UUID userId) {
		return this.users.findById(userId)
			.map(this.mapper::toInternalDto)
			.orElseThrow(() -> AccountErrors.notFound("Ressource introuvable."));
	}

	@Override
	@Transactional(readOnly = true)
	public PageDto<UserDto> searchUsers(UUID adminId, UserStatus status, int page, int size) {
		this.accounts.findActive(adminId);
		Set<UserStatus> statuses = (status == null) ? EnumSet.allOf(UserStatus.class) : EnumSet.of(status);
		Sort byName = Sort.by(Sort.Order.asc("fullName").ignoreCase(), Sort.Order.asc("id"));
		return PageDto
			.of(this.users.findByStatusIn(statuses, PageRequest.of(page, size, byName)).map(this.mapper::toDto));
	}

	@Override
	@Transactional
	public UserDto changeStatus(UUID adminId, UUID userId, UserStatus status) {
		this.accounts.findActive(adminId);
		User user = this.users.findById(userId).orElseThrow(() -> AccountErrors.notFound("Compte introuvable."));
		if (status == UserStatus.SUSPENDED && user.isAdmin()) {
			throw new BusinessException(HttpStatus.CONFLICT, "INVALID_ACCOUNT_STATE",
					"Un compte administrateur ne peut pas être suspendu.");
		}
		user.changeStatus(status);
		return this.mapper.toDto(this.users.saveAndFlush(user));
	}

	private User create(RegisterRequest request, Role role) {
		return save(new User(request.fullName(), request.email(), request.phone(),
				this.passwordEncoder.encode(request.password()), role));
	}

	/** The unique constraint decides, so two simultaneous requests cannot use the same email. */
	private User save(User user) {
		try {
			return this.users.saveAndFlush(user);
		}
		catch (DataIntegrityViolationException ex) {
			if (AccountErrors.violates(ex, "users_email_key")) {
				throw new BusinessException(HttpStatus.CONFLICT, "EMAIL_ALREADY_EXISTS",
						"Cette adresse email est déjà utilisée.");
			}
			throw ex;
		}
	}

}
