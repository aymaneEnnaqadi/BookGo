package com.bookgo.service.impl;

import java.util.UUID;

import com.bookgo.entity.User;
import com.bookgo.exception.BusinessException;
import com.bookgo.repository.UserRepository;

import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Component;

/** Reads the account behind a token. */
@Component
class AccountReader {

	private final UserRepository users;

	AccountReader(UserRepository users) {
		this.users = users;
	}

	/** The token stays valid for hours, so the account is read again for each operation. */
	User findActive(UUID userId) {
		User user = this.users.findById(userId)
			.orElseThrow(() -> new BusinessException(HttpStatus.UNAUTHORIZED, "UNAUTHENTICATED",
					"Votre session a expiré. Reconnectez-vous."));
		if (!user.isActive()) {
			throw AccountErrors.inactive("Ce compte est suspendu.");
		}
		return user;
	}

}
