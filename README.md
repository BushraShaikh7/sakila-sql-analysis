# Sakila SQL Analysis

15 business questions answered in MySQL on the Sakila film-rental database. The questions are based on what UK junior data analyst job ads ask for: management reporting, sales performance, customer behaviour, pricing and data quality. Every result was checked against a known total before I wrote down the finding.

## Dataset

Sakila is MySQL's sample database for a DVD rental business with two stores. It has 16 tables, including 599 customers, 1,000 films, 4,581 inventory copies, 16,044 rentals and 16,044 payments. The total revenue is 67,406.56, and that number is the check for most questions.

It is a sample database, not a real company, so the findings describe this data only. Download it from the [official MySQL page](https://dev.mysql.com/doc/sakila/en/) (I have not copied the data files into this repo).

## Skills used

- Joins across up to six tables (inner and left)
- Aggregation with `group by` and `having`
- CTEs (`with`) to build a result in steps
- Window functions: `rank`, `lag`, running totals, share of total, averages per group
- Subqueries, including `not in` with nested brackets
- `case when` for grouping and labelling
- Date functions: `datediff`, `year`, `month`, `interval`
- Data quality checks: reconciling totals, finding missing matches with left joins

## Questions and findings

| # | Question | Finding |
|---|----------|---------|
| 1 | Monthly rentals, revenue and average payment | July 2005 is the busiest month (28,368.91). The data covers May to August 2005 plus a small batch in February 2006. |
| 2 | Monthly revenue, running total and share | July (42.09%) and August (35.71%) bring in about 78% of revenue. |
| 3 | Rentals by film rating, with share | Rentals are spread evenly. PG-13 is highest (22.34%) and G lowest (17.28%). |
| 4 | Revenue and average payment per staff member | The two staff members are almost level: 33,482.50 and 33,924.06. |
| 5 | Top 5 countries by revenue, with share | India 9.83%, China 8.60%, United States 6.10%, Japan 5.15%, Mexico 4.91%. Together they are 34.59% of revenue. |
| 6 | Revenue per store | Counting by the store that owned the rented copy gives 33,679.79 and 33,726.77. Counting by the customer's registered store gives 36,997.53 and 30,409.03, so the definition changes the answer. |
| 7 | Customers with no rental in the last 30 days of the data | 441 of 599 customers (about 74%), though the data has few recent rentals. |
| 8 | Customers who rented once or more than once | All 599 customers rented more than once. |
| 9 | Three customer value groups by total payments | Low 204, Medium 349, High 46. Most customers are mid-value. |
| 10 | Average days between a customer's rentals | Most customers rent every 2 to 4 days on average. |
| 11 | Top 3 films by revenue in each category | Ranked within each category with `rank() over (partition by ...)`. |
| 12 | Films with inventory that were never rented | None. All 958 films with copies were rented. 42 films have no copies at all. |
| 13 | Films above their category's average replacement cost | Compared each film with its own category average using a window function. |
| 14 | Rentals with no payment, and payments with no rental | Both are zero. Rentals and payments match exactly. |
| 15 | Late returns by category, and rentals not returned | About 45% of rentals are returned late. Category 15 is worst (about 50%) and category 16 best (about 36%). 183 rentals (about 1%) were not returned. |

## How I checked the results

- Revenue questions are checked against the total of 67,406.56.
- Customer questions are checked against 599 customers (for example 441 at risk plus 158 active).
- Rental questions are checked against 16,044 rentals (for example 8,592 on time, 7,269 late and 183 not returned).
- Shares are checked to add up to 100.

## Definitions and limits

- **Revenue** is the sum of `payment.amount`.
- **Late** means days kept (`datediff(return_date, rental_date)`) is greater than the film's `rental_duration`. A rental with no return date is counted as not returned.
- **Revenue per store** (Q6) is shown two ways, because "store" can mean the store that owned the copy or the store where the customer registered.
- The rental data runs from May to August 2005 plus a small batch in February 2006, so questions about "recent" activity (Q7) reflect the shape of the data.

## How to run

1. Install MySQL and MySQL Workbench.
2. Load `sakila-schema.sql`, then `sakila-data.sql` from the official download.
3. Open `sakila_analysis.sql` in Workbench and run each question in turn.

## About

Built by Bushra as part of my move into data analysis. I am looking for a junior data analyst role. [www.linkedin.com/in/bushra-shaikh-697b77207]
