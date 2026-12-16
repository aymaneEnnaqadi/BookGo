package com.bookgo.service;

import com.bookgo.dto.AuthDto;
import com.bookgo.dto.LoginRequest;

public interface IAuthService {

	AuthDto login(LoginRequest request);

}
