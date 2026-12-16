package com.bookgo.mapper;

import com.bookgo.dto.InternalUserDto;
import com.bookgo.dto.UserDto;
import com.bookgo.entity.User;

import org.springframework.stereotype.Component;

@Component
public class UserMapper {

	public UserDto toDto(User user) {
		return new UserDto(user.getId(), user.getFullName(), user.getEmail(), user.getPhone(),
				user.getRoles().stream().sorted().toList(), user.getStatus());
	}

	public InternalUserDto toInternalDto(User user) {
		return new InternalUserDto(user.getId(), user.getFullName(), user.isActive(),
				user.getRoles().stream().sorted().toList());
	}

}
