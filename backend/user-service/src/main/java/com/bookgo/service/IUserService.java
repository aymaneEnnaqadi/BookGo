package com.bookgo.service;

import java.util.UUID;

import com.bookgo.dto.InternalUserDto;
import com.bookgo.dto.PageDto;
import com.bookgo.dto.RegisterRequest;
import com.bookgo.dto.UpdateProfileRequest;
import com.bookgo.dto.UserDto;
import com.bookgo.entity.UserStatus;

public interface IUserService {

	/** Public registration: always a MEMBER. */
	UserDto register(RegisterRequest request);

	/** Creates the administrator, unless there is already one. Returns whether it was created. */
	boolean createFirstAdmin(RegisterRequest request);

	UserDto getProfile(UUID userId);

	UserDto updateProfile(UUID userId, UpdateProfileRequest request);

	InternalUserDto getInternalUser(UUID userId);

	/** All the accounts, sorted by name. A null status means all of them. */
	PageDto<UserDto> searchUsers(UUID adminId, UserStatus status, int page, int size);

	/** Suspends or reactivates an account. An administrator account is never suspended. */
	UserDto changeStatus(UUID adminId, UUID userId, UserStatus status);

}
