-- ===========================================================================
-- Project: Event-Driven Metadata Ledger
-- Description: Create the central logging table with deduplication logic.
-- ===========================================================================

CREATE TABLE IF NOT EXISTS public.s3_file_logs (
                                                   id          SERIAL PRIMARY KEY,
                                                   object_name TEXT NOT NULL,
                                                   s3_location TEXT NOT NULL,
                                                   uploaded_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                                                   mod_time    TIMESTAMP,
                                                   mod_date    DATE DEFAULT CURRENT_DATE,

    -- The "Anti-Duplicate" Constraint
    -- This ensures the same file version isn't logged twice.
                                                   CONSTRAINT unique_s3_event UNIQUE (s3_location, mod_time)
    );

-- Indexes for performance
CREATE INDEX IF NOT EXISTS idx_mod_date ON public.s3_file_logs(mod_date);

-- Comment for Glue Data Catalog clarity
COMMENT ON TABLE public.s3_file_logs IS 'Audit trail for S3 ingestion. Deduplication enforced on s3_location + mod_time.';