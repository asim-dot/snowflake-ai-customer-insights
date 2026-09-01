# ADR 004: Snowpark Python (not Cortex AI) for review enrichment

## Status
Accepted

## Context
The original Phase 4 plan was to use Snowflake Cortex AI functions
(SENTIMENT, COMPLETE, TRANSLATE, Cortex Search) to enrich the Portuguese
customer review text with sentiment, classification, summarization, and
semantic search. On testing, `SNOWFLAKE.CORTEX.SENTIMENT`, `AI_SENTIMENT`,
and `SNOWFLAKE.CORTEX.COMPLETE` all returned errors on this trial account:
Cortex AI Functions are restricted for trial accounts without a payment
method on file (Snowflake's own documentation confirms a daily credit
cap even for accounts that do get partial access; this account returned
a hard block instead). Adding a payment method was explicitly ruled out
for this project.

## Decision
Replace the Cortex-based enrichment layer with **Snowpark Python dbt
models**, using a curated Portuguese sentiment lexicon and rule-based
keyword classification, both running natively as Python inside
Snowflake's Snowpark sandbox - no external API calls, no internet
access required, no additional cost beyond existing warehouse credits.

Full semantic search (originally planned via Cortex Search + embeddings)
is descoped to a **TF-IDF + cosine similarity** search, implemented as a
Python stored procedure using scikit-learn. This is a materially
different technique from true embedding-based semantic search (it
matches on lexical similarity, not learned meaning), and is documented
here as a deliberate, honest substitution rather than presented as
equivalent.

## Reasoning

**Why analyze in Portuguese rather than translate first:**
- The original plan used Cortex TRANSLATE before sentiment analysis.
  Without Cortex, translation would require an external API call, which
  Snowpark's default sandboxed UDF environment cannot make (no internet
  access without configuring an External Access Integration, which adds
  significant setup complexity for marginal benefit here).
- A Portuguese-language sentiment lexicon applied directly to the
  original text avoids translation entirely, and avoids the accuracy
  loss that comes from analyzing sentiment on machine-translated text.

**Why dbt Python models over standalone Snowpark UDFs:**
- Keeps the enrichment step inside the same dbt DAG as everything else
  (staging -> intermediate -> marts -> ai_enriched), so `dbt run` builds
  the whole pipeline in one command, with the same testing and
  documentation conventions already established in Phase 2.

**Why this still demonstrates the intended skill:**
- Snowpark Python (not just Cortex) is itself a distinct, valued skill
  in current data engineering job descriptions - this pivot ends up
  demonstrating a second AI/ML-adjacent Snowflake capability instead of
  only one.

## Trade-offs accepted
- Rule-based sentiment/classification is less nuanced than an LLM's
  contextual understanding (e.g., sarcasm, mixed sentiment within one
  review are handled poorly by lexicon lookup).
- TF-IDF search will miss semantically related but lexically different
  matches (e.g., searching "atraso" won't surface a review that only
  says "chegou depois do prazo" with no shared keywords) - a known,
  documented limitation vs. true embedding search.
- If this project is later run on a paid Snowflake account, the
  intended production path is to swap this layer back to Cortex AI
  Functions and Cortex Search - the dbt model interfaces are structured
  so that swap only touches the enrichment layer, not anything upstream.

## Alternatives considered
- **Add a payment method to unlock Cortex.** Rejected per explicit
  preference to keep this on the no-card free trial.
- **Skip AI enrichment entirely, move to Phase 5.** Rejected - the
  Snowpark Python approach preserves the "AI-native pipeline" story
  the project was built around, while adding a genuinely rare skill
  (dbt Python models) rather than dropping a whole phase.
