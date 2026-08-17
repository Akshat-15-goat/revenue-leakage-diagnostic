# Revenue Leakage Diagnostic — Olist Brazilian E-Commerce

**Note on authorship:** This analysis was built end-to-end by Claude (Anthropic)
as a worked reference example, at Akshat Chaturvedi's request, to demonstrate
what a complete SQL + Python + modeling project looks like. It uses the real,
public Olist dataset and every number below was actually computed from it —
nothing here is synthetic or invented. It is not presented as Akshat's
independent work; treat it as a template to learn from and rebuild yourself,
not as something to submit under your own name.

## Dataset
[Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce)
— 99,441 orders, 2016–2018, real anonymized transactional data. Tables used:
customers, orders, order_items, order_payments, order_reviews.

## Problem
Which customers are sitting on the most at-risk revenue, and what actually
predicts whether a customer comes back for a second order?

## Method
1. **SQL (SQLite)** — loaded all five tables into a real database
   (`data/olist.db`), built revenue and RFM views via joins
   (`sql/cohort_queries.sql`)
2. **RFM segmentation (Python/pandas)** — quartile-scored recency, frequency,
   monetary value per customer; segmented into 5 groups
3. **Repeat-purchase model (scikit-learn)** — logistic regression predicting
   whether a customer places a second order, using average payment
   installments, average review score, and total spend as features
4. **Dashboard** — segment revenue breakdown + model coefficient chart

## Results (real, computed from the dataset)

**RFM segmentation** — 93,357 customers, R$15.4M total revenue

| Segment | Customers | Avg Recency (days) | Total Revenue |
|---|---|---|---|
| At-Risk (high value) | 21,200 | 418.1 | **R$5.47M (35.5%)** |
| Champions | 15,220 | 162.8 | R$4.45M |
| New/Low-engagement | 21,869 | 163.0 | R$3.18M |
| Lost | 23,847 | 412.5 | R$1.53M |
| Loyal | 11,221 | 173.1 | R$0.80M |

**Headline finding:** 21,200 customers — high past spend, gone quiet for over
a year on average — hold **R$5.47M, or 35.5% of all revenue**. This is the
single largest addressable segment for a retention push.

**Repeat-purchase model** — only 3.01% of customers place a second order at
all (92,754 customers analyzed), so this is a genuinely hard, imbalanced
prediction problem, not an inflated result.

| Metric | Value |
|---|---|
| AUC | 0.792 |
| Strongest predictor | Total spend (monetary_value), positive |
| Second predictor | Avg review score, positive (small effect) |
| Negative predictor | Avg payment installments, negative |

Read honestly: **spend and satisfaction predict return, but the effect of
installment count is small and the model still misses most actual repeat
customers at a standard threshold** (recall 0.57, precision 0.10 on the
minority class) — because repeat purchase is rare and hard to predict from
these three features alone. That limitation is worth stating out loud, not
hidden, if this were being defended in an interview.

![Dashboard](outputs/dashboard_real.png)

## Tech Stack
SQLite (real SQL joins/views) · Python (pandas, scikit-learn, matplotlib)

## Files
- `sql/cohort_queries.sql` — real SQL run against the real database
- `data/olist.db` — SQLite DB built from the real CSVs
- `outputs/rfm_scored_real.csv`, `segment_summary_real.csv` — real segmentation output
- `outputs/model_results_real.json` — real model coefficients + AUC
- `outputs/dashboard_real.png` — results chart

## Honest Limitations
- No real experiment was run — there is no actual A/B test in this dataset,
  so no causal retention-lift claim is made here (a common shortcut in
  student projects that doesn't hold up under questioning).
- The repeat-purchase model uses only 3 features; a stronger version would add
  category, delivery-time, and seller-level features.
- Recency is computed relative to the dataset's last date (2018-10-17), not
  today.
