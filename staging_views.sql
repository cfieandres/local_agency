-- Staging View for Canonical Agency Data
-- Source: DATA_LAKE.BIA_ANALYTICS.LOCAL_AGENCY_SOURCE
-- Purpose: Provides a clean, consistent interface to the ground truth agency data.
CREATE OR REPLACE VIEW VW_CANONICAL_AGENCIES_STAGING AS
SELECT
    id AS canonical_id,  -- Unique identifier for the canonical agency
    name,                -- Name of the canonical agency
    zip                  -- Zip code of the canonical agency
FROM
    DATA_LAKE.BIA_ANALYTICS.LOCAL_AGENCY_SOURCE;

-- Staging View for Scraped Agency Data
-- Source: agency_list_carrier_map (derived from local_agency.sql)
-- Purpose: Provides a clean, consistent interface to the scraped agency data, selecting key fields for matching.
CREATE OR REPLACE VIEW VW_SCRAPED_AGENCIES_STAGING AS
SELECT
    PLACE_ID AS scraped_id,          -- Unique identifier for the scraped agency (e.g., Google Place ID)
    AGENCY_NAME AS name,             -- Name of the scraped agency
    ZIP AS zip,                      -- Zip code of the scraped agency
    FORMATTED_ADDRESS AS address,    -- Full formatted address for context
    CITY AS city,                    -- City of the scraped agency
    STATE AS state                   -- State of the scraped agency
FROM
    agency_list_carrier_map; -- This table is the final output of the provided local_agency.sql script
