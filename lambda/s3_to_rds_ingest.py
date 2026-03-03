
import json
import urllib.parse
import boto3
import psycopg2
import os
from datetime import datetime
from botocore.config import Config


s3_config = Config(
    connect_timeout=2,
    read_timeout=2,
    retries={'max_attempts': 0}
)

s3 = boto3.client(
    's3',
    region_name='us-east-1',
    config=s3_config
)
# Fetch env variables
DB_HOST = os.environ.get('DB_HOST')
DB_NAME = os.environ.get('DB_NAME')
DB_USER = os.environ.get('DB_USER')
DB_PASS = os.environ.get('DB_PASS')
DB_PORT = os.environ.get('DB_PORT', '5432')

def get_db_connection():
    # This is the ONLY version of this function now
    print(f"DEBUG: Attempting connection to {DB_HOST} on port {DB_PORT}...")
    try:
        conn = psycopg2.connect(
            host=DB_HOST,
            database=DB_NAME,
            user=DB_USER,
            password=DB_PASS,
            port=DB_PORT,
            connect_timeout=5  # This forces it to fail in 5s so the error is visible!
        )
        print("DEBUG: Connection successful!")
        return conn
    except Exception as e:
        print(f"DEBUG: Connection failed! Error: {e}")
        raise e

def lambda_handler(event, context):
    print("DEBUG: Lambda started.")

    bucket = event['Records'][0]['s3']['bucket']['name']
    key = urllib.parse.unquote_plus(event['Records'][0]['s3']['object']['key'], encoding='utf-8')

    print(f"DEBUG: Triggered by file: {key} in bucket: {bucket}")

    conn = None

    try:
        # S3 Metadata check
        print(f"DEBUG: Manually fetching metadata for bucket: test-bucket-2428-0 and key: {key}")

        # HARDCODING BUCKET NAME TEMPORARILY
        response = s3.head_object(Bucket='test-bucket-2428-0', Key=key)

        object_name = key

        s3_location = f"s3://{bucket}/{key}"
        mod_date = response['LastModified'].date()
        mod_time = response['LastModified'].time()

        print(f"DEBUG: Metadata found. Mod Date: {mod_date}")

        # Connection attempt
        conn = get_db_connection()
        cur = conn.cursor()

        # The 'ON CONFLICT' clause tells Postgres:
        # "If you see this filename again, just update the timestamps instead of failing."
        insert_query = """
            INSERT INTO s3_file_logs (object_name, s3_location, mod_date, mod_time, uploaded_at)
            VALUES (%s, %s, %s, %s, %s)
            ON CONFLICT (object_name)
            DO UPDATE SET
                mod_date = EXCLUDED.mod_date,
                mod_time = EXCLUDED.mod_time,
                uploaded_at = EXCLUDED.uploaded_at;
        """

        cur.execute(insert_query, (object_name, s3_location, mod_date, mod_time, datetime.now()))
        conn.commit()
        cur.close()

        print("Success: Record inserted into RDS.")
        return {'statusCode': 200, 'body': json.dumps(f"Processed {key}")}

    except Exception as e:
        print(f"CRITICAL ERROR: {str(e)}")
        raise e
    finally:
        if conn:
            conn.close()