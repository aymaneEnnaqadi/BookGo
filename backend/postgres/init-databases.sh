#!/bin/bash
# Runs once, when the PostgreSQL volume is empty: one database per service, each with its own user.
set -euo pipefail

create_database() {
	psql -v ON_ERROR_STOP=1 -v db="$1" -v user="$2" -v password="$3" --username "$POSTGRES_USER" <<-'SQL'
		CREATE ROLE :"user" LOGIN PASSWORD :'password';
		CREATE DATABASE :"db" OWNER :"user";
		REVOKE ALL ON DATABASE :"db" FROM PUBLIC;
	SQL
}

create_database users_db "$USERS_DB_USER" "$USERS_DB_PASSWORD"
create_database books_db "$BOOKS_DB_USER" "$BOOKS_DB_PASSWORD"
create_database deliveries_db "$DELIVERIES_DB_USER" "$DELIVERIES_DB_PASSWORD"
