-- Profiles every staging column and writes docs/profile_results.csv
\set ON_ERROR_STOP on
\encoding UTF8

CREATE TEMP TABLE profile (
  table_name text, column_name text, total_rows bigint, null_rows bigint,
  null_pct numeric, distinct_values bigint, candidate_key boolean,
  looks_like text, min_value text, max_value text, sample_value text
);

DO $$
DECLARE r record; kind text; expr text;
BEGIN
  FOR r IN
    SELECT table_name, column_name FROM information_schema.columns
    WHERE table_schema = 'staging'
      AND column_name NOT IN ('loaded_at','source_file','batch_id')
    ORDER BY table_name, ordinal_position
  LOOP
    EXECUTE format($q$
      SELECT CASE
        WHEN count(%1$I) = 0 THEN 'empty'
        WHEN bool_and(%1$I ~ '^-?[0-9]+(\.[0-9]+)?$') THEN 'number'
        WHEN bool_and(%1$I ~ '^\d{4}-\d{2}-\d{2}( \d{2}:\d{2}:\d{2})?$') THEN 'date'
        ELSE 'text' END
      FROM (SELECT nullif(%1$I,'') AS %1$I FROM staging.%2$I) s $q$, r.column_name, r.table_name) INTO kind;

    expr := CASE WHEN kind = 'number' THEN format('%I::numeric', r.column_name)
                 ELSE format('%I', r.column_name) END;

    -- Free-text review comments are not copied into the output.
    EXECUTE format($q$
      INSERT INTO profile
      SELECT %1$L, %2$L, count(*), count(*) - count(%2$I),
             round(100.0 * (count(*) - count(%2$I)) / nullif(count(*),0), 2),
             count(DISTINCT %2$I),
             count(DISTINCT %2$I) = count(*),
             %3$L,
             CASE WHEN %2$L LIKE 'review_comment%%' THEN NULL ELSE min(%4$s)::text END,
             CASE WHEN %2$L LIKE 'review_comment%%' THEN NULL ELSE max(%4$s)::text END,
             CASE WHEN %2$L LIKE 'review_comment%%' THEN NULL ELSE min(%2$I) END
      FROM (SELECT nullif(%2$I,'') AS %2$I FROM staging.%1$I) s $q$, r.table_name, r.column_name, kind, expr);
  END LOOP;
END $$;

\copy (SELECT * FROM profile) TO 'docs/profile_results.csv' WITH (FORMAT csv, HEADER true)
SELECT count(*) AS columns_profiled FROM profile;
