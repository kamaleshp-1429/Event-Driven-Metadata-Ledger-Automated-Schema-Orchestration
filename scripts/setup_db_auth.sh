#!/bin/bash

# ===========================================================================
# Script: setup_db_auth.sh
# Description: Automates the password encryption downgrade to MD5 for AWS Glue.
# Requires: psql installed locally and a .env file in the root directory.
# ===========================================================================

# Exit immediately if a command exits with a non-zero status
set -e

# 1. Verify psql is installed
if ! command -v psql &> /dev/null; then
    echo "Error: 'psql' is not installed or not in your PATH."
    echo "Please install the PostgreSQL client to run this script."
    exit 1
fi

# 2. Load environment variables from the root .env file
ENV_FILE="../.env"
if [ -f "$ENV_FILE" ]; then
    echo "Loading environment variables from $ENV_FILE..."
    export $(grep -v '^#' $ENV_FILE | xargs)
else
    echo "Error: .env file not found at $ENV_FILE"
    echo "Create a .env file with DB_HOST, DB_USER, and DB_PASSWORD."
    exit 1
fi

# 3. Ensure required variables are set
: "${DB_HOST:?Need to set DB_HOST in .env}"
: "${DB_USER:?Need to set DB_USER in .env}"
: "${DB_PASSWORD:?Need to set DB_PASSWORD in .env}"

echo "Connecting to RDS instance at $DB_HOST..."

# 4. Execute the SQL commands to force MD5 encryption
# We export PGPASSWORD so psql doesn't prompt for it interactively
export PGPASSWORD=$DB_PASSWORD

psql -h "$DB_HOST" -U "$DB_USER" -d "postgres" -c "
    SET password_encryption = 'md5';
    ALTER USER $DB_USER WITH PASSWORD '$DB_PASSWORD';
"

echo "✅ Successfully re-hashed the password for '$DB_USER' using MD5."
echo "AWS Glue driver (Auth Type 10) issue should now be resolved."