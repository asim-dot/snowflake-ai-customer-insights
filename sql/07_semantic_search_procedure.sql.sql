-- ============================================================
-- TF-IDF + cosine similarity search over review text.
-- Documented substitute for Cortex Search (unavailable on this
-- trial account without a payment method - see docs/adr_004).
--
-- This matches on lexical/keyword similarity, NOT learned semantic
-- meaning - a real limitation vs. true embedding-based search,
-- called out explicitly rather than presented as equivalent.
-- ============================================================

USE ROLE SYSADMIN;
USE WAREHOUSE AI_WH;
USE DATABASE ECOMM_ANALYTICS;
USE SCHEMA AI_ENRICHED;

CREATE OR REPLACE PROCEDURE search_reviews(query_text STRING, top_n INT DEFAULT 10)
RETURNS TABLE (review_id STRING, order_id STRING, review_comment_message STRING, similarity_score FLOAT)
LANGUAGE PYTHON
RUNTIME_VERSION = '3.10'
PACKAGES = ('snowflake-snowpark-python', 'pandas', 'pyarrow', 'scikit-learn')
HANDLER = 'search_reviews_handler'
AS
$$
import pandas as pd
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.metrics.pairwise import cosine_similarity

def search_reviews_handler(session, query_text: str, top_n: int = 10):
    df = session.table("ECOMM_ANALYTICS.AI_ENRICHED.REVIEW_SENTIMENT_ENRICHED").to_pandas()
    df = df[df["REVIEW_COMMENT_MESSAGE"].notna()].reset_index(drop=True)

    corpus = df["REVIEW_COMMENT_MESSAGE"].tolist()

    # Rebuilds the TF-IDF matrix on every call - fine for this dataset's
    # size (~99k reviews), but a known limitation at larger scale.
    # A production version would precompute and cache the matrix
    # (e.g. refresh on a schedule) rather than rebuild it per search.
    vectorizer = TfidfVectorizer(max_features=5000)
    tfidf_matrix = vectorizer.fit_transform(corpus)

    query_vec = vectorizer.transform([query_text])
    similarities = cosine_similarity(query_vec, tfidf_matrix).flatten()

    df["SIMILARITY_SCORE"] = similarities
    results = df.sort_values("SIMILARITY_SCORE", ascending=False).head(top_n)

    return session.create_dataframe(
        results[["REVIEW_ID", "ORDER_ID", "REVIEW_COMMENT_MESSAGE", "SIMILARITY_SCORE"]]
    )
$$;

-- ---- Test it ----
-- Try a query in Portuguese since the review text is Portuguese -
-- e.g. "atraso na entrega" (delivery delay), "produto com defeito"
-- (defective product), "otimo atendimento" (great service).
CALL search_reviews('atraso na entrega', 10);