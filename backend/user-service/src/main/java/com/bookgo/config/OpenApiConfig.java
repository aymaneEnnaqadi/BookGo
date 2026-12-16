package com.bookgo.config;

import io.swagger.v3.oas.models.Components;
import io.swagger.v3.oas.models.OpenAPI;
import io.swagger.v3.oas.models.info.Info;
import io.swagger.v3.oas.models.security.SecurityRequirement;
import io.swagger.v3.oas.models.security.SecurityScheme;
import io.swagger.v3.oas.models.security.SecurityScheme.Type;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

@Configuration
public class OpenApiConfig {

	@Bean
	OpenAPI openApi() {
		return new OpenAPI().info(new Info().title("BookGo — User Service")
			.description("Comptes, authentification, rôles et livreurs")
			.version("v1"))
			.components(new Components()
				.addSecuritySchemes("token", new SecurityScheme().type(Type.HTTP).scheme("bearer").bearerFormat("JWT"))
				.addSecuritySchemes("service", new SecurityScheme().type(Type.HTTP).scheme("basic")))
			.addSecurityItem(new SecurityRequirement().addList("token"));
	}

}
