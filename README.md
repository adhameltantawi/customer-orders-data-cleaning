# Customer Orders — Data Cleaning & Analysis

**Tool:** BigQuery (SQL)  
**Dataset:** `intrepid-charge-485812-r5.customer_orders.customer_orders_sheet1`

---

## Repository Structure

```
customer-orders-cleaning/
│
├── README.md
├── customer_orders_raw.csv
├── cleaning_steps.sql
└── combined_query.sql
```

| File | Description |
|------|-------------|
| `customer_orders_raw.csv` | Original raw dataset — never modified |
| `cleaning_steps.sql` | Each cleaning problem solved in a separate query |
| `combined_query.sql` | All steps merged into one CTE query |

---

## Dataset Overview

15 rows · 10 columns · 6 countries

| Column | Type | Description |
|--------|------|-------------|
| `order_id` | INTEGER | Unique order identifier |
| `customer_name` | STRING | Full name of the customer |
| `email` | STRING | Customer email address |
| `order_date` | STRING | Order date — 3 inconsistent formats |
| `product_name` | STRING | Product ordered |
| `quantity` | STRING | Quantity — mixed numeric and text |
| `price` | STRING | Unit price — inconsistent formatting |
| `country` | STRING | Customer country — inconsistent naming |
| `order_status` | STRING | Current order status |
| `notes` | STRING | Free-text notes |

---

## Phase 1 — Ask 🤔

**Can we trust this data enough to analyze it?**

Before writing any SQL, I listed everything I needed to verify:

- Are order statuses consistent enough to group and count?
- Are product names stored uniformly across all rows?
- Are there duplicate orders inflating our numbers?
- Is quantity actually numeric?
- Are dates, prices, countries, and emails reliable?

If any of these are broken, any analysis built on top of them is wrong.

---

## Phase 2 — Prepare 📦

A full inspection of the raw data revealed **12 quality issues** across 8 columns:

| Problem | Example | Rows |
|---------|---------|------|
| Inconsistent `order_status` | `"Delivered"`, `"delivered"`, `"DELIVERED"` | 1001, 1002, 1008 |
| Inconsistent `product_name` | `"apple watch"`, `"Iphone 14"`, `"iPhone 14"` | 1002, 1008, 1015 |
| Word-based `quantity` | `"two"` instead of `2` | 1003 |
| Mixed-case `customer_name` | `"john smith"`, `"SARAH THOMPSON"` | 1002, 1003 |
| NULL `customer_name` | No name recorded | 1009 |
| Duplicate orders | Same email + product, 3 entries | 1001, 1002, 1007 |
| Invalid email | `ankit@@patel.com` | 1006 |
| Incomplete email | `aisha.khan@outlook` | 1010 |
| NULL `product_name` | No product recorded | 1006 |
| Inconsistent `country` | `"usa"`, `"USA"`, `"United States"`, `"US"` | Multiple |
| Inconsistent `price` | `"$399.99"`, `"1,099.00"`, empty | 1002, 1008, 1014 |
| Inconsistent `order_date` | `2023-11-02`, `11/02/2023`, `2023/10/30` | 1002, 1003 |

---

## Phase 3 — Process 🔧

Each query in `cleaning_steps.sql` targets one specific issue. Here is what was fixed and how:

| Column | Fix |
|--------|-----|
| `order_status` | `LOWER()` + `LIKE` maps all variations to one label |
| `product_name` | Same pattern — ⚠️ bug fixed: original code checked `order_status` instead of `product_name` |
| `quantity` | `"two"` mapped to `2`, rest cast with `SAFE_CAST` to `INT64` |
| `customer_name` | `INITCAP()` normalizes casing, NULLs excluded |
| `country` | All variations (`"usa"`, `"US"`, `"United States"`) mapped to one standard label |
| `price` | `REGEXP_REPLACE` strips `$` and commas, cast to `FLOAT64` |
| `email` | Regex validates format — invalid emails returned as `NULL` |
| `order_date` | 3 formats detected by pattern, each parsed to `DATE` type |
| Duplicates | `ROW_NUMBER()` keeps earliest `order_id` per email + product |

---

## Phase 4 — Analyze 📊

With clean data, I can now reliably answer:

- **Which products sell the most?** → `GROUP BY product_name`, `SUM(quantity)`
- **What is the delivery success rate?** → Count `Delivered` vs total
- **Which products are returned most?** → Samsung Galaxy flagged in 4 rows (1003, 1005, 1011, 1013)
- **Revenue by country** → Possible after cleaning `price` and standardizing `country`
- **Duplicate rate** → 15 rows → 10 after deduplication = **5 duplicates (33%)**

---

## Phase 5 — Share 📢

`combined_query.sql` is ready to be used as a **View** in BigQuery, a **source table** for Looker Studio, or a **CTE** in any downstream analysis.

---

## Phase 6 — Act ✅

| Finding | Action |
|---------|--------|
| 33% duplicate rate | Add deduplication logic at the order intake source |
| Invalid emails | Add email validation at signup |
| Samsung Galaxy returns | Investigate product quality — 4 return/refund rows |
| Missing prices | Fix at source — revenue totals are incomplete |

---
