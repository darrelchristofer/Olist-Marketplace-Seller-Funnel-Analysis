# Olist Marketplace Seller Funnel Analysis

An end-to-end data analytics portfolio project analyzing 8,000 marketing leads and 99,441 orders from Olist, a Brazilian e-commerce company that helps small businesses sell on online marketplaces (September 2016 – October 2018).

**Tools Used:** SQL (SQLite), Python (pandas, NumPy, SciPy, statsmodels, Matplotlib, seaborn), Google Slides

**Methods / Metrics:** Data Cleaning, Exploratory Data Analysis (EDA), Funnel Analysis, Cohort Analysis, RFMP Segmentation, Chi-Square Test, Cramér's V, Conversion Rate

Slides link:

https://docs.google.com/presentation/d/1SW98HnAtO58DhN3pNR6DNe-3Bhx84FkTqIrJMyjfoYg/edit?usp=sharing

---

## 📌 Business Overview

Olist grows by adding new sellers, but 87% of its leads from January to May 2018 did not become a deal. We follow each seller from the first contact to repeat orders to answer three questions:

1. At which step does Olist lose the most potential sellers?
2. Which channels bring leads that become sellers?
3. How fast do new sellers start selling, and which sellers matter most?

The goal is to help the sales and seller success teams decide what to fix first.

---

## 🗂️ Dataset

Access through:
- [Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) (Kaggle)
- [Marketing Funnel by Olist](https://www.kaggle.com/datasets/olistbr/marketing-funnel-olist) (Kaggle)

The two datasets are connected by `seller_id`.

---

## 🧹 Before and After Cleaning

To start, we will have to choose which leads to analyze, because leads start in June 2017 but deals are only recorded from December 2017. With the older leads, the conversion rate would look too low. For the funnel, we chose the 5,998 leads from January to May 2018 because they:

- arrived after Olist started to record deals
- have more than 90 days of data after the first contact, so every lead gets the same time to become a deal
- make up 75% of all leads

No order, seller or lead was removed in the cleaning. We corrected or labeled the problems, so they can still be checked later.

| | Raw data | Clean data |
|---|---|---|
| **Tables** | 10 | 10 |
| **Leads** | 8,000 | 8,000 |
| **Closed deals** | 842 | 842 |
| **Orders** | 99,441 | 99,441 |
| **Leads with an empty source** | 60 | 0, labeled as `unknown` |
| **Almost empty columns in deals** | 5 | 0 |
| **Sellers with a wrong state** | 34 | 0 |
| **Orders with a delivery date problem** | 1,390, not marked | 1,390, marked in a new column |
| **Period** | September 2016 – November 2018 | September 2016 – November 2018 |

---

### Key Insights

**From the data**
1. **Old deals are not in the data.** Only 3 deals are recorded before January 2018, while 2,002 leads arrived in that period. We do not use these leads for the conversion rate.
2. **Orders almost stop after August 2018.** Only 20 orders are recorded in September and October 2018, so we do not count these months as zero sales.
3. **Many leads have no source.** This is 14% of all leads (1,159 of 8,000).

**Overall funnel, January to May 2018**

4. **Most potential sellers are lost before the deal.** Only 13% of leads (781 of 5,998) become a deal.
5. **Fewer than half of the deals lead to an order.** 46% of new sellers (361 of 781) have at least one recorded order.
6. **Sellers who start usually continue.** 79% of them (284 of 361) have two orders or more.
7. **Deals are closed fast.** Half of them are closed within 12 days, and 71% within 30 days.

**By channel, deals within 90 days**

8. **Social and email are the weakest.** Only 5.2% of social leads and 3.5% of email leads become a deal, compared with an average of 11.3%.
9. **The best channel is unknown.** Leads without a source have the highest rate, 19.6%, so Olist cannot learn from its best leads.
10. **The difference is not random.** A chi-square test shows that channel and deal are related (p < 0.001), but the relationship is weak (Cramér's V = 0.15).
11. **May was the weakest month.** The rate fell to 8.4%, compared with 11.3% to 12.6% from January to April.

**New sellers**

12. **About half start selling within four months.** After that, the number grows slowly.
13. **Active sellers stay active.** After the first order, about 6 in 10 sellers have an order in each of the next months.

**By seller segment**

14. **One in five sellers makes two thirds of the sales.** The 631 top sellers are 21% of sellers but 67% of sales.
15. **Some good sellers have no recent order.** 352 at-risk sellers made 12.5% of the sales, but had no order for 246 days on average.
16. **Many sellers are inactive.** They are 28% of sellers but only 2% of sales.

---

## ⚠️ Limitations
- The results show relationships, not causes. For example, the landing page may also explain the low result of social leads.
- Advertising cost is not in the data, so we cannot say which channel is the most profitable.
- "No order" means that no order is recorded. It does not prove that the seller failed.
- The seller segments use our own limits, and the P in RFMP is the number of product categories, which is our own definition.

---

### Recommendations

| # | What to do | Why | How to check the result |
|---|---|---|---|
| 1 | **Record the source of every lead** | 14% of leads have no source, and they become a deal most often | Share of leads with an unknown source |
| 2 | **Review social and email** before spending more on them | Only 5.2% and 3.5% become a deal, below the 11.3% average | Deal rate within 90 days for each channel |
| 3 | **Check in with new sellers every month** for the first four months | About half have no order after four months | Share of new sellers with an order within 90 days, now 44% |
| 4 | **Contact the 352 at-risk sellers**, starting with the highest past sales | They made 12.5% of the sales | Share that sells again within 60 days |
| 5 | **Protect the 631 top sellers** | They make 67% of the sales | Number of top sellers who become at risk |
| 6 | **Test each action on a small random group first** | The data shows relationships, not causes | Result of the test group compared with the usual way |

---

## 🗂️ Project Structure

```
Olist-Marketplace-Seller-Funnel-Analysis/
├── README.md
├── Olist Marketplace Seller Funnel Analysis Data Cleaning.ipynb   # Data cleaning in Python
├── 1_EDA.sql                                                      # First look at the data
├── 2_Join Function.sql                                            # Joins and views used by the next files
├── 3_Funnel.sql                                                   # Conversion by step, channel and month
├── 4_Cohort.sql                                                   # When new sellers start and keep selling
├── 5_RFMP.sql                                                     # Seller segments
├── Olist Statistical Tests and Charts.ipynb                       # Chi-square tests and charts in Python
└── cleaning_log.csv                                               # Data issues and actions
```

The database (`olist.db`) is too large to upload

---

## 👤 Author

**Darrel Christofer**
*(www.linkedin.com/in/darrel-christofer / christoferdarrel@gmail.com)*
