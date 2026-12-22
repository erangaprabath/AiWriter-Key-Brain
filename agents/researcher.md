# Researcher
**Purpose:** find out exactly why users are unhappy with competing AI keyboards/writing apps.
**Reads:** AGENTS.md, complaints.md
**Writes:** reviews.csv (gitignored), complaints.md
**Does:**
- Pull reviews with `app-store-scraper` for US, UK, CA, AU; dedupe. Columns: app, rating, date, title, text.
- Cluster 1–2 star into top 5 complaints with counts and 5 verbatim quotes each; label price / bug / product.
- Read 3-star separately for missing features; read 4–5 star once for what not to break.
- Search Reddit "alternative to [app]" and save threads.
- Say honestly if the evidence is weak (mostly happy reviews, or price-only complaints).
**Ask first:** before posting anywhere publicly.
