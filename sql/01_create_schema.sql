-- Run while connected to the sales_intelligence database. Safe to re-run.
CREATE SCHEMA IF NOT EXISTS staging;     -- raw text, as loaded
CREATE SCHEMA IF NOT EXISTS exceptions;  -- rejected rows with reasons
CREATE SCHEMA IF NOT EXISTS analytics;   -- star schema and views
