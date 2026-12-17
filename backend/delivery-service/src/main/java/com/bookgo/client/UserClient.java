package com.bookgo.client;

import java.util.Optional;
import java.util.UUID;

import com.bookgo.dto.DriverEligibilityDto;
import com.bookgo.dto.InternalUserDto;
import com.bookgo.exception.BusinessException;

import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestClient;

/** Calls the internal API of user-service. */
@Component
public class UserClient {

	private static final String SERVICE = "user-service";

	private final RestClient http;

	UserClient(InternalApi api) {
		this.http = api.clientOf(SERVICE);
	}

	/** The token stays valid for hours, so the state of the account is asked before each change. */
	public InternalUserDto getActiveUser(UUID id) {
		InternalUserDto user = find("/internal/users/{id}", id, InternalUserDto.class)
			.orElseThrow(() -> new BusinessException(HttpStatus.UNAUTHORIZED, "UNAUTHENTICATED",
					"Votre session a expiré. Reconnectez-vous."));
		if (!user.active()) {
			throw new BusinessException(HttpStatus.FORBIDDEN, "ACCOUNT_INACTIVE", "Ce compte est suspendu.");
		}
		return user;
	}

	/** The driver profile of an account. Empty when the member never applied. */
	public Optional<DriverEligibilityDto> findDriver(UUID userId) {
		return find("/internal/drivers/by-user/{userId}/eligibility", userId, DriverEligibilityDto.class);
	}

	private <T> Optional<T> find(String path, UUID id, Class<T> type) {
		try {
			return Optional
				.ofNullable(InternalApi.call(SERVICE, () -> this.http.get().uri(path, id).retrieve().body(type)));
		}
		catch (BusinessException ex) {
			if (ex.getStatus() == HttpStatus.NOT_FOUND) {
				return Optional.empty();
			}
			throw ex;
		}
	}

}
