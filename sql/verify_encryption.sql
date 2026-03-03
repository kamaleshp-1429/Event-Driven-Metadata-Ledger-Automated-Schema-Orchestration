-- ===========================================================================
-- Project: Event-Driven Metadata Ledger
-- Description: Diagnostic and remediation script for AWS Glue JDBC auth errors.
-- Target: PostgreSQL (RDS)
-- ===========================================================================

-- ===========================================================================
-- PART 1: DIAGNOSTICS
-- ===========================================================================

-- 1. Check the active password encryption parameter for the current session.
-- Expected output for AWS Glue compatibility: 'md5'
-- If output is 'scram-sha-256', the Glue 9.4 driver will throw an Auth Type 10 error.
SHOW password_encryption;

-- 2. Check if the setting is controlled by the RDS Parameter Group or the Session.
SELECT name, setting, reset_val, source
FROM pg_settings
WHERE name = 'password_encryption';

-- 3. Standard query to view the user's password hash format.
-- Note: AWS RDS restricts access to pg_shadow, so pg_user is used.
-- Passwords will display as '********' for non-superusers, making the Glue
-- connection test the ultimate verification method.
SELECT usename, passwd
FROM pg_user
WHERE usename = 'postgres';


-- ===========================================================================
-- PART 2: REMEDIATION (The "Auth Type 10" Fix)
-- ===========================================================================
/*
  Instructions:
  If the Glue connection fails with "The authentication type 10 is not supported",
  uncomment and execute the block below to force an MD5 hash generation.
*/

-- SET password_encryption = 'md5';
-- ALTER USER postgres WITH PASSWORD 'insert_secure_password_here';