"""
dbt Python model - runs on Snowpark, no external API calls.

Enriches Portuguese-language review text with:
  - sentiment_score: -1.0 to 1.0, from a small curated PT lexicon
  - sentiment_label: positive / negative / neutral
  - category: rule-based keyword match against common complaint/praise topics

See docs/adr_004_cortex_unavailable_snowpark_pivot.md for why this
replaces the originally-planned Cortex AI approach.
"""

def model(dbt, session):
    dbt.config(
        materialized="table",
        packages=["pandas", "pyarrow"],  # both required for to_pandas() to work
    )

    reviews = dbt.ref("stg_order_reviews").to_pandas()

    # --- Small curated Portuguese sentiment lexicon ---
    # Not exhaustive - a real production version would use a proper
    # PT sentiment lexicon (e.g. SentiLex-PT) loaded from a stage.
    positive_words = {
        "otimo", "ótimo", "excelente", "adorei", "perfeito", "recomendo",
        "bom", "boa", "rapido", "rápido", "gostei", "maravilhoso",
        "satisfeito", "chegou", "qualidade", "top", "show", "eficiente",
    }
    negative_words = {
        "ruim", "pessimo", "péssimo", "horrivel", "horrível", "atraso",
        "atrasado", "demora", "demorou", "defeito", "quebrado", "errado",
        "cancelado", "nao", "não", "reclamacao", "reclamação", "problema",
        "veio", "faltando", "danificado", "decepcionado",
    }

    category_keywords = {
        "shipping": {"entrega", "atraso", "atrasado", "demora", "prazo", "transportadora", "correio"},
        "product_quality": {"qualidade", "defeito", "quebrado", "danificado", "material"},
        "pricing": {"preco", "preço", "caro", "valor", "barato"},
        "customer_service": {"atendimento", "suporte", "resposta", "vendedor"},
        "positive_experience": {"otimo", "ótimo", "excelente", "adorei", "recomendo", "perfeito"},
    }

    def score_sentiment(text):
        if not text or not isinstance(text, str):
            return 0.0
        words = text.lower().replace(",", " ").replace(".", " ").split()
        pos = sum(1 for w in words if w in positive_words)
        neg = sum(1 for w in words if w in negative_words)
        total = pos + neg
        if total == 0:
            return 0.0
        return round((pos - neg) / total, 3)

    def label_sentiment(score):
        if score > 0.15:
            return "positive"
        elif score < -0.15:
            return "negative"
        return "neutral"

    def classify_category(text):
        if not text or not isinstance(text, str):
            return "uncategorized"
        words = set(text.lower().replace(",", " ").replace(".", " ").split())
        best_category, best_overlap = "uncategorized", 0
        for category, keywords in category_keywords.items():
            overlap = len(words & keywords)
            if overlap > best_overlap:
                best_category, best_overlap = category, overlap
        return best_category

    reviews["SENTIMENT_SCORE"] = reviews["REVIEW_COMMENT_MESSAGE"].apply(score_sentiment)
    reviews["SENTIMENT_LABEL"] = reviews["SENTIMENT_SCORE"].apply(label_sentiment)
    reviews["CATEGORY"] = reviews["REVIEW_COMMENT_MESSAGE"].apply(classify_category)

    return reviews[[
        "REVIEW_ID", "ORDER_ID", "REVIEW_SCORE",
        "REVIEW_COMMENT_MESSAGE", "SENTIMENT_SCORE", "SENTIMENT_LABEL", "CATEGORY",
    ]]