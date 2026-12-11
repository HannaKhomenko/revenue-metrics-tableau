# Revenue Metrics Dashboard

**SQL · PostgreSQL · Tableau Public**

An interactive dashboard built on payment data of a mobile games company. Payments are prepared in SQL (monthly revenue per user, new / returned / churned flags, expansion and contraction), exported to CSV, and turned into a Tableau dashboard that shows what drives the change of revenue and paid users from month to month.

🔗 **[Open the interactive dashboard on Tableau Public](https://public.tableau.com/views/Revenue_metrics_17964786670670/RevenueMetrics?:language=en-US&:sid=&:redirect=auth&:display_count=n&:origin=viz_share_link)**

> Training project (course dataset).

[![Revenue Metrics Dashboard](images/dashboard.png)](images/dashboard.png)

---

## 🎯 Goal

Help a product team understand why monthly revenue changes and where players are lost:

- How much revenue do we get each month, and from how many paying users?
- What drives the change: new users, returning users, higher or lower payments, or churn?
- How fast do we lose paying users and revenue?
- Which segments (language, age, game, device) bring more revenue and keep users longer?

---

## 🗂 Data

Two tables in the PostgreSQL schema `project`:

| Table | Role | Content |
| --- | --- | --- |
| `games_paid_users` | Users | 383 paying users: `user_id`, `game_name`, `language`, `has_older_device_model`, `age` |
| `games_payments` | Payments | 3,026 payments from 01.03.2022 to 31.12.2022: `user_id`, `game_name`, `payment_date`, `revenue_amount_usd` |

Data checks before the analysis: no NULL values, no negative amounts, no payments of unknown users.

---

## 🔧 Approach

### 1. SQL: one dataset for Tableau

Three CTEs:

1. `monthly_revenue`: revenue per user per calendar month.
2. `settlement_months`: for every user-month, the previous and next paid month (`LAG`, `LEAD`) and the previous month revenue.
3. `metrics`: flags and amounts for each user-month:

| Flag | Rule |
| --- | --- |
| **New** | no previous paid month |
| **Returned** | previous paid month exists, but it is not the previous calendar month |
| **Expansion** | paid in the previous month too, and paid more |
| **Contraction** | paid in the previous month too, and paid less |
| **Churned** | no payment in the next calendar month |

The final query joins user attributes and returns 1,392 rows (one row per user per paid month). The result is exported to CSV and loaded into Tableau Public.

Final query: [`sql/revenue_metrics.sql`](sql/revenue_metrics.sql)

### 2. Tableau: calculated fields and parameters

| Metric | Formula |
| --- | --- |
| **MRR** | sum of payments per month |
| **Paid Users** | distinct users per month |
| **ARPPU** | MRR / Paid Users |
| **Churn Rate** | churned users of the previous month / Paid Users of the previous month |
| **Revenue Churn Rate** | churned revenue of the previous month / MRR of the previous month |
| **LT** | 1 / Churn Rate |
| **LTV** | ARPPU × LT |

Key decisions:

- **Churn is shifted by one month.** In the data, churn is stored in the last paid month. A user is lost in the next month, so Tableau shows churn with `LOOKUP(..., -1)` (a table calculation, similar to `LAG` in SQL).
- **December artifact.** All 189 December users formally "churn" in January, which is not in the data. After the shift they disappear, and December is excluded from the churn rate by group.
- **Returned users are a separate category.** Without it, the balance of paid users and MRR does not add up.
- **Percentages are shares of sums,** not averages of percentages.
- **Parameters:** `Group by` (Language / Age group / Game / Device model) and `Bin size` (5 / 10 / 15 years).

Balance checks (they match for every month):

- change of Paid Users = New + Returned - Churned
- change of MRR = New + Returned + Expansion + Contraction - Churned revenue

### 3. Dashboard

| Block | Content |
| --- | --- |
| **Filters** | date range, language, age |
| **Parameters** | `Group by`, `Bin size` |
| **KPI cards** | MRR, Paid Users, ARPPU, Churn Rate, Revenue Churn Rate, LTV: last month of the selected range and the change vs. the previous month |
| **KPI period label** | The caption above the cards (`KPI data for: Dec 2022`) shows which month the cards describe. It changes with the date filter |
| **MRR and New MRR** | line chart by month |
| **Churn Rates** | users and revenue churn by month |
| **MRR Change Factors** | New, Returned, Expansion, Contraction, Churned and the net change |
| **Paid Users Change Factors** | New, Returned, Churned and the net change |
| **ARPPU and LTV by group** | grouped by the `Group by` parameter |
| **LT by Age Group** | age groups set by `Bin size`, with the number of users in each group |

Design: fixed canvas 1300 × 850 px, "Slate Lilac" palette. Growth factors use cool colors, losses use warm colors, and the same color means the same factor on every chart.

---

## 📈 Results

### Key findings

- **Revenue grew about six times.** MRR rose from **$1,491** in March to a peak of **$9,344** in October. In December it was **$8,440** with **189** paying users.
- **November was the weakest month.** MRR fell by **$919**: churn was high and there were few new users.
- **Users leave faster than revenue.** In December, Churn Rate is **34.0%** and Revenue Churn Rate is **23.1%**. The users who leave pay less than the average.
- **Expansion and contraction cancel each other.** Total expansion is **$13,702** and total contraction is **-$13,203**, so growth mostly comes from new and returned users.
- **Returned users matter.** There were **152** returns after a pause, worth **$5,905**.
- **Users aged 20-29 stay longest.** LT is about **4.0** months (age groups of 10 years).
- **Game 3 has the highest ARPPU and LTV** (LTV about **$161**, games 1 and 2 about **$23** and **$28**).

### Notes and limits

- MRR here means **monthly revenue from in-game payments**, not subscriptions, so it does not guarantee future revenue.
- Small groups (fewer than 15 users) give unstable LT and LTV. For example, the `en` language has only 8 users and a very high LTV. The dashboard shows the number of users and marks small groups with a lighter color.
- KPI cards always describe the **last month of the selected date range**: if the range ends in October, the label shows `Oct 2022` and the cards show October with the change vs. September.
- For a single selected month, churn-based values are not available and cards show `n/a`.

---

## 🖼 Screenshots

The parameters `Group by` and `Bin size` change the bottom charts. Examples:

**Age Group, bin size 5**  
[![Age groups, bin 5](images/dashboard-age-bin5.png)](images/dashboard-age-bin5.png)

**Group by Device Model**  
[![Group by device model](images/dashboard-device-model.png)](images/dashboard-device-model.png)

---

## 🛠 Skills demonstrated

| Area | Skills |
| --- | --- |
| **SQL** | CTEs, window functions (`LAG`, `LEAD`), `CASE`, joins, aggregation |
| **Tableau** | calculated fields, table calculations (`LOOKUP`, `SIZE`), parameters, dual axis, dashboard layout, filters, tooltips |
| **Product analytics** | MRR, ARPPU, churn, LT, LTV, factors of revenue change |
| **Data quality** | data checks, control totals, balance checks, edge cases (December artifact, small groups) |

---

## 📁 Repository structure

```
revenue-metrics-tableau/
├── README.md
├── sql/
│   └── revenue_metrics.sql
└── images/
    ├── dashboard.png
    ├── dashboard-age-bin5.png
    └── dashboard-device-model.png
```
