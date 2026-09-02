import streamlit as st
import pandas as pd
from snowflake.snowpark.context import get_active_session

st.set_page_config(page_title="Customer Insights Platform", layout="wide")
session = get_active_session()

st.title("AI-Enriched Customer Insights Platform")
st.caption(
    "Snowflake + dbt + Snowpark Python pipeline · "
    "AI enrichment built with Snowpark (not Cortex AI - restricted on "
    "this trial account, see docs/adr_004)"
)

tab_overview, tab_products, tab_sentiment, tab_search = st.tabs(
    ["Revenue Overview", "Product Performance", "Customer Sentiment", "Review Search"]
)

# ---------------------------------------------------------------
# Tab 1: Revenue overview (monthly_revenue Dynamic Table + customer_summary)
# ---------------------------------------------------------------
with tab_overview:
    st.subheader("Monthly Revenue Trend")
    st.caption("Sourced from a Snowflake Dynamic Table (1hr target lag) - see docs/adr_003")

    revenue_df = session.table("ECOMM_ANALYTICS.MARTS.MONTHLY_REVENUE").to_pandas()
    revenue_df = revenue_df.sort_values("ORDER_MONTH")

    col1, col2 = st.columns([2, 1])
    with col1:
        st.line_chart(revenue_df.set_index("ORDER_MONTH")["TOTAL_REVENUE"])
    with col2:
        st.metric("Total Orders (all time)", f"{int(revenue_df['TOTAL_ORDERS'].sum()):,}")
        st.metric("Total Revenue (all time)", f"R$ {revenue_df['TOTAL_REVENUE'].sum():,.2f}")
        st.metric("Avg Order Value", f"R$ {revenue_df['AVG_ORDER_VALUE'].mean():,.2f}")

    st.divider()
    st.subheader("Customer Segments")
    st.caption(
        "customer_unique_id is masked and rows are region-restricted "
        "depending on your role (RBAC + row access policy - see docs/adr_005)"
    )

    customers_df = session.table("ECOMM_ANALYTICS.MARTS.CUSTOMER_SUMMARY").to_pandas()

    seg_counts = customers_df["CUSTOMER_SEGMENT"].value_counts()
    col3, col4 = st.columns(2)
    with col3:
        st.bar_chart(seg_counts)
    with col4:
        st.dataframe(
            customers_df[[
                "CUSTOMER_UNIQUE_ID", "CUSTOMER_STATE", "TOTAL_ORDERS",
                "LIFETIME_VALUE", "CUSTOMER_SEGMENT",
            ]].sort_values("LIFETIME_VALUE", ascending=False).head(20),
            use_container_width=True,
        )

# ---------------------------------------------------------------
# Tab 2: Product performance
# ---------------------------------------------------------------
with tab_products:
    st.subheader("Top Products by Revenue")

    products_df = session.table("ECOMM_ANALYTICS.MARTS.PRODUCT_PERFORMANCE").to_pandas()
    products_df = products_df.dropna(subset=["TOTAL_REVENUE"]).sort_values(
        "TOTAL_REVENUE", ascending=False
    )

    top_n = st.slider("Show top N products", 5, 50, 15)
    st.dataframe(products_df.head(top_n), use_container_width=True)

    st.bar_chart(
        products_df.head(top_n).set_index("PRODUCT_ID")["TOTAL_REVENUE"]
    )

# ---------------------------------------------------------------
# Tab 3: Sentiment overview (Snowpark Python AI enrichment - Phase 4)
# ---------------------------------------------------------------
with tab_sentiment:
    st.subheader("Review Sentiment Overview")
    st.caption(
        "Sentiment scored via a curated Portuguese lexicon in a dbt Python "
        "(Snowpark) model - not Cortex AI. See docs/adr_004 for why."
    )

    reviews_df = session.table("ECOMM_ANALYTICS.AI_ENRICHED.REVIEW_SENTIMENT_ENRICHED").to_pandas()

    col5, col6, col7 = st.columns(3)
    label_counts = reviews_df["SENTIMENT_LABEL"].value_counts()
    with col5:
        st.metric("Positive Reviews", int(label_counts.get("positive", 0)))
    with col6:
        st.metric("Neutral Reviews", int(label_counts.get("neutral", 0)))
    with col7:
        st.metric("Negative Reviews", int(label_counts.get("negative", 0)))

    st.bar_chart(label_counts)

    st.divider()
    st.subheader("Review Categories")
    st.caption("Rule-based keyword classification, not an LLM classifier - see docs/adr_004")
    category_counts = reviews_df["CATEGORY"].value_counts()
    st.bar_chart(category_counts)

    st.divider()
    st.subheader("Lowest-Sentiment Products")
    st.caption("Products with the most negative average sentiment - worth investigating first")

    product_sentiment_df = session.table(
        "ECOMM_ANALYTICS.AI_ENRICHED.PRODUCT_SENTIMENT_SUMMARY"
    ).to_pandas()
    worst_products = product_sentiment_df[
        product_sentiment_df["REVIEW_COUNT"] >= 3
    ].sort_values("AVG_SENTIMENT_SCORE").head(10)
    st.dataframe(worst_products, use_container_width=True)

# ---------------------------------------------------------------
# Tab 4: Review search (TF-IDF search procedure - Cortex Search substitute)
# ---------------------------------------------------------------
with tab_search:
    st.subheader("Search Customer Reviews")
    st.caption(
        "TF-IDF + cosine similarity search (not Cortex Search / embeddings - "
        "see docs/adr_004 for the honest limitations of this substitute). "
        "Reviews are in Portuguese - try queries like 'atraso na entrega' "
        "(delivery delay) or 'produto com defeito' (defective product)."
    )

    query_text = st.text_input("Search reviews", placeholder="atraso na entrega")
    top_n_results = st.slider("Number of results", 5, 25, 10)

    if st.button("Search") and query_text:
        with st.spinner("Searching..."):
            results = session.call("ECOMM_ANALYTICS.AI_ENRICHED.SEARCH_REVIEWS", query_text, top_n_results)
            results_df = results if isinstance(results, pd.DataFrame) else session.sql(
                f"CALL ECOMM_ANALYTICS.AI_ENRICHED.search_reviews('{query_text}', {top_n_results})"
            ).to_pandas()
            st.dataframe(results_df, use_container_width=True)