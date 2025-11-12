-- This script will run on first container startup
-- Create a user for Laravel application

ALTER SESSION SET CONTAINER=FREEPDB1;

-- Create Laravel user
CREATE USER laravel IDENTIFIED BY laravel_password;

-- Grant necessary privileges
GRANT CONNECT, RESOURCE, DBA TO laravel;
GRANT CREATE SESSION TO laravel;
GRANT UNLIMITED TABLESPACE TO laravel;

-- Grant additional privileges for Laravel operations
GRANT CREATE TABLE TO laravel;
GRANT CREATE VIEW TO laravel;
GRANT CREATE SEQUENCE TO laravel;
GRANT CREATE TRIGGER TO laravel;
GRANT CREATE PROCEDURE TO laravel;

EXIT;
