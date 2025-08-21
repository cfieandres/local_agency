# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

This is a research agent for M&A analysis of auto insurance agencies. The core component is a single Python script (`agent.py`) that:

- Uses OpenAI's API to power an agentic loop
- Scrapes and analyzes insurance agency websites 
- Generates structured JSON reports for acquisition decision-making
- Operates through iterative tool calls to gather comprehensive data

## Architecture

**Single File Design**: The entire agent is contained in `agent.py` for simplicity and portability.

**Core Components**:
- `get_page_content()`: Web scraping tool using requests + BeautifulSoup
- `run_agentic_analysis()`: Main orchestrator managing the LLM conversation loop
- Tool calling system with OpenAI's function calling API
- JSON schema validation for consistent output format

**Flow**: Homepage → Key pages (About/Team/Services/Contact) → Analysis → Scoring → JSON Report

## Dependencies

```bash
pip install openai>=1.0 requests beautifulsoup4
```

## Environment Setup

Required environment variable:
```bash
export OPENAI_API_KEY="your-api-key-here"
```

## Usage

```bash
python agent.py
```

The script outputs a formatted JSON report to stdout with:
- Agency information and recommendation (Buy/Pass)
- Scoring breakdown across 6 criteria categories  
- Principal contact details
- Raw data including founding year, product lines, staff roster

## Key Configuration

- **Model**: Uses `o4-mini` for cost efficiency
- **Safety Limit**: MAX_TURNS = 7 to prevent infinite loops
- **Target URL**: Currently hardcoded to ProAssurance but easily configurable
- **User Agent**: Identifies as 'AgencyLens-Bot/1.0'

## Scoring Logic

- Total possible score: 100 points across 6 categories
- **Buy recommendation**: Requires total_score >= 45 AND "Auto" in product lines
- **Pass recommendation**: All other scenarios
- Missing data gets sensible defaults (0 for numbers, "Unknown" for strings)