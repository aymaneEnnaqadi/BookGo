package com.bookgo.service.impl;

import java.time.Duration;
import java.time.Instant;

import com.bookgo.dto.AuthDto;
import com.bookgo.dto.LoginRequest;
import com.bookgo.entity.User;
import com.bookgo.exception.BusinessException;
import com.bookgo.mapper.UserMapper;
import com.bookgo.repository.UserRepository;
import com.bookgo.service.IAuthService;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.security.oauth2.jwt.JwtClaimsSet;
import org.springframework.security.oauth2.jwt.JwtEncoder;
import org.springframework.security.oauth2.jwt.JwtEncoderParameters;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class AuthServiceImpl implements IAuthService {

	private final UserRepository users;

	private final UserMapper mapper;

	private final PasswordEncoder passwordEncoder;

	private final JwtEncoder jwtEncoder;

	private final Duration tokenValidity;

	private final String unknownUserHash;

	public AuthServiceImpl(UserRepository users, UserMapper mapper, PasswordEncoder passwordEncoder,
			JwtEncoder jwtEncoder, @Value("${bookgo.jwt.validity}") Duration tokenValidity) {
		this.users = users;
		this.mapper = mapper;
		this.passwordEncoder = passwordEncoder;
		this.jwtEncoder = jwtEncoder;
		this.tokenValidity = tokenValidity;
		this.unknownUserHash = passwordEncoder.encode("unknown-user");
	}

	@Override
	@Transactional(readOnly = true)
	public AuthDto login(LoginRequest request) {
		User user = this.users.findByEmail(request.email()).orElse(null);
		// An unknown email costs the same time as a wrong password, so it cannot be recognised.
		String hash = (user != null) ? user.getPasswordHash() : this.unknownUserHash;
		boolean passwordMatches = this.passwordEncoder.matches(request.password(), hash);
		if (user == null || !passwordMatches) {
			throw new BusinessException(HttpStatus.UNAUTHORIZED, "INVALID_CREDENTIALS",
					"Email ou mot de passe incorrect.");
		}
		if (!user.isActive()) {
			throw AccountErrors.inactive("Ce compte est suspendu. Vous ne pouvez pas vous connecter.");
		}
		return new AuthDto(createToken(user), "Bearer", this.tokenValidity.toSeconds(), this.mapper.toDto(user));
	}

	private String createToken(User user) {
		Instant now = Instant.now();
		JwtClaimsSet claims = JwtClaimsSet.builder()
			.subject(user.getId().toString())
			.claim("roles", user.getRoles().stream().map(Enum::name).sorted().toList())
			.issuedAt(now)
			.expiresAt(now.plus(this.tokenValidity))
			.build();
		return this.jwtEncoder.encode(JwtEncoderParameters.from(claims)).getTokenValue();
	}

}
