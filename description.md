Product Requirements - “Day-1 Name-Match Hot Fix for Agency Scrapes”

1. Purpose
Stop drowning in near-duplicate agency names by shipping a same-day, deterministic matcher that links scraped agencies to the canonical list with ≥90 % precision—no ML, no LLM, no budget bleed.

2. Scope (What Ships in 24 h)
Canonicalization UDFs (Snowflake/Python):

CLEAN_NAME(text) → lower-case, strip accents, kill punctuation, drop common corporate suffixes (e.g., inc, llc, s.a.; initial list based on common terms, extensible via data analysis), squash whitespace.

TOKEN_SET(text) → alphabetic tokens (a-z only) ≥3 chars, sorted. Applied *after* aliasing.

Alias / Stop-Word Tables (BIA_ANALYTICS.AGENCY_NAME_RULES):

ALIAS → “st farm”, “statefarm” → “state farm”.
    *   **Population Strategy:**
        *   Initial population with common abbreviations (e.g., St. → Saint).
        *   Iteratively expand by analyzing unmatched names and common variations.
        *   Focus on phonetic similarities and frequent misspellings.

IGNORE → generic junk: “insurance”, “agency”, “services”.
    *   **Population Strategy:**
        *   Initial population with common generic business terms (e.g., "group", "company", "solutions", "financial", in addition to "insurance", "agency", "services").
        *   Iteratively expand by analyzing high-frequency, low-value tokens from `TOKEN_SET` outputs.

Blocking Keys (SQL view):
    *   FIRST_TWO_TOKENS (derived from `CLEAN_NAME` output after aliasing and stop-word removal).
    *   SOUNDEX(first_token) (calculated on the `first_token` *after* aliasing).
    *   ZIP_CODE:
        *   **Benefit:** Significantly reduces candidate pairs by geographically restricting comparisons, improving performance and precision.
        *   **Logic:** If `ZIP_CODE` is present and valid in both scraped and canonical records, they must match. If missing/invalid in one or both, this specific blocking condition is bypassed for that pair, and other blocking keys take precedence.
    *   Reduces candidate pairs by >90 %.

Similarity Ensemble (in-DB):
    *   Jaro-Winkler on canonicalized strings (output of `CLEAN_NAME` after aliasing).
    *   Token-set Jaccard (on output of `TOKEN_SET`).
    *   Weighted score = 0.6 * Jaro-Winkler + 0.4 * Jaccard.
    *   Threshold: 0.88 (designed to be easily adjustable, e.g., as a UDF parameter or configuration setting).

Output Tables:
    *   MATCHED_AGENCY (scraped_id, truth_id, score).
    *   UNMATCHED_AGENCY (scraped_id, clean_name, comments).
        *   `comments` field will include classifications like:
            *   "No candidate pairs found"
            *   "Low score: [actual_score]"
            *   "Potential new agency"
            *   "Requires manual review - [specific reason, if identifiable]"

One-Pager KPI Dashboard (Tableau):
    *   Match-rate, false-positive sample, top 20 unmatched tokens.

Out of scope: model training, human labeling UI, address matching, carrier logic.

3. Users & Pain Points
Data Ops need a reliable ID to merge carrier and rating data—duplicates explode joins.
Analytics can’t segment production by captive vs independent because “State Farm of OK” is invisible.
Sales Ops waste hours deduping lists manually.

4. Success Metrics
Metric	Target (Day-1)
Precision (manual QA of 200 pairs)	≥ 90 %
Recall vs rule-of-thumb*	≥ 85 %
Runtime on full scrape (≈200 k rows)	< 5 min

*Recall estimated using alias coverage; full audit later.

5. Technical Design Snapshot
scss
Copy
Edit
┌──────────────┐          ┌─────────────┐
│ SCRAPED_RAW  │──clean──▶│ SCRAPED_CLEAN│  (SCRAPED_CLEAN incorporates aliasing)
└──────────────┘          └─────────────┘
        │                          │
        └─block key─┐        ┌─block key─┘
                    ▼        ▼
            ┌─────────────────────┐
            │   CANDIDATE_PAIRS   │ (≤5 M)
            └─────────────────────┘
                    │  score()
                    ▼
            ┌─────────────────────┐
            │  MATCHED_AGENCY     │
            └─────────────────────┘
                    ▼
              Tableau KPI
All compute lives in Snowflake Snowpark Python; no data leaves the warehouse.
The `SCRAPED_RAW` table's structure and formation from sources like `AGENCY_LIST_GOOGLE`, `tmp_discover`, `tmp_serp` will be detailed by the (forthcoming) `local_agency.sql` file.

6. Data Inputs
Table	Role
DATA_LAKE.BIA_ANALYTICS.LOCAL_AGENCY_SOURCE	Ground truth agencies (id, name, zip).
AGENCY_LIST_GOOGLE, tmp_discover, tmp_serp (in SQL file)	Scraped agencies. (Details of consolidation into SCRAPED_RAW to be provided in `local_agency.sql`).
BIA_ANALYTICS.AGENCY_NAME_RULES                 Alias and Stop-Word definitions.
