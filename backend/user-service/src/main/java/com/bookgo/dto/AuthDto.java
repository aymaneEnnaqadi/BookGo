package com.bookgo.dto;

public record AuthDto(String accessToken, String tokenType, long expiresInSeconds, UserDto user) {
}
