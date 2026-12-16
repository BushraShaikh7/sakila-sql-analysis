-- SAKILA: 15 business questions (from real UK junior data analyst ad themes)
-- Rules: blank page first. Predict first. Check against a known total.
-- Known total to keep: select sum(amount) from payment;  gives 67,406.56 (16,044 payments)

use sakila;

-- A. MANAGEMENT INFORMATION

-- Q1. Monthly report: number of rentals, total revenue and average payment per month.
-- Check: the monthly counts add up to 16,044 and the revenues to 67,406.56.
-- Finding: July 2005 is the busiest month (28,368.91). The data has no rows from Sep 2005 to Jan 2006,
-- and only 182 payments in Feb 2006, so the data stops and restarts rather than showing a business trend.

select count(r.rental_id) as no_rental, sum(p.amount),
avg(amount) as average, year(payment_date) as each_year,
month(payment_date) as each_month
from payment p
join rental r
on p.rental_id=r.rental_id
group by each_year, each_month;

-- Q2. Revenue per month with a running total, and each month's share of the total revenue.
-- Check: the running total ends at 67,406.56 and the shares add up to about 100.
-- Finding: July (42.09%) and August (35.71%) together bring in about 78% of all revenue.

with running_total as
(
select sum(amount) as revenue, year(payment_date) as each_year, month(payment_date) as each_month
from payment
group by each_year, each_month
),
total as
(
select revenue, each_year, each_month,
sum(revenue) over (order by each_year, each_month) as total_rev,
sum(revenue) over () as grand_total
from running_total
)
select round(revenue/grand_total*100,2) as share_ptc, total_rev, each_year, each_month, grand_total
from total
order by each_year, each_month;

-- Q3. Rentals by film rating (G, PG, PG-13, R, NC-17) and each rating's share of all rentals.
-- Check: the five counts add up to 16,044.
-- Finding: rentals are spread evenly. PG-13 is highest (22.34%) and G is lowest (17.28%).

with rating_numbers as
(
select count(r.rental_id) as numbers, f.rating
from film f
join inventory i
on f.film_id = i.film_id
join rental r
on i.inventory_id = r.inventory_id
group by f.rating
),
shares as
(
select numbers, rating,
sum(numbers) over () as each_share
from rating_numbers
)
select round((numbers/each_share*100),2) as percentage,
numbers, rating
from shares;

-- B. SALES PERFORMANCE

-- Q4. Revenue and average payment per staff member, and which store they work in.
-- Check: 33,482.50 + 33,924.06 = 67,406.56.
-- Finding: the two staff members are almost level. Mike Hillyer (store 1) 33,482.50, average payment 4.16.
-- Jon Stephens (store 2) 33,924.06, average payment 4.25.

select sum(p.amount) as revenue, avg(p.amount) as avg_staff_payment,
s.staff_id, t.store_id, s.first_name, s.last_name
from payment p
join staff s
on p.staff_id= s.staff_id
join store t
on s.store_id =t.store_id
group by s.staff_id, t.store_id, s.first_name, s.last_name;

-- Q5. Top 5 countries by revenue, with their share of the total (customer > address > city > country).
-- Check: the top 5 shares add up to 34.59 (the share is out of all countries, not just the top 5).
-- Finding: India 9.83%, China 8.60%, United States 6.10%, Japan 5.15%, Mexico 4.91%.
-- Revenue is spread across many countries, with no single dominant market.

with countries as
(
select  o.country, sum(p.amount) as revenue
from customer u
join address a
on u.address_id=a.address_id
join city c
on a.city_id=c.city_id
join country o
on c.country_id=o.country_id
join payment p
on u.customer_id =p.customer_id
group by o.country
),
shares as
(
select revenue, country,
sum(revenue) over () as grand_total
from countries
)
select round((revenue/grand_total*100),2) as percentage, country, revenue
from shares
order by revenue  desc
limit 5;

-- Q6. Revenue per store (film copies belong to a store through inventory).
-- Definition used: revenue by the store whose copy was rented.
-- Check: 33,679.79 + 33,726.77 = 67,406.56.
-- Finding: the two stores earn almost the same from their own stock.

select sum(p.amount) as revenue, i.store_id
from inventory i
join rental r
on i.inventory_id = r.inventory_id
join payment p
on r.rental_id=p.rental_id
group by i.store_id;

-- Comparison: revenue by the store where the customer is registered (a different definition).
-- This gives 36,997.53 for store 1 and 30,409.03 for store 2, so the definition changes the answer.

select sum(p.amount) as revenue, s.store_id
from customer c
join store s
on c.store_id = s.store_id
join payment p
on c.customer_id=p.customer_id
group by s.store_id;

-- C. CUSTOMERS
-- Q7. Customers with no rental in the last 30 days of the data (at risk of leaving).
-- Check: 441 customers with no recent rental + 158 with a recent rental = 599 customers.
-- Finding: about 74% look at risk, but the data has few recent rentals (see Q1), so this reflects the data.
 
 select customer_id, first_name, last_name from customer
 where customer_id not in
 (select customer_id from rental where rental_date >
 (select max(rental_date) from rental) - interval 30 day);

-- Check query: customers who did rent in the last 30 days of the data (158).

select count(distinct customer_id)
from rental
where rental_date > (select max(rental_date) from rental) - interval 30 day;

-- Q8. How many customers rented only once, and how many rented more than once.
-- Check: the groups add up to 599.
-- Finding: all 599 customers rented more than once, so there are no one-time customers.

with per_customer as
(
select customer_id, count(rental_id) as rentals
from rental
group by customer_id
)
select count(customer_id) as customers,
case when rentals = 1 then 'rented once' else 'rented more' end as rental_group
from per_customer
group by  rental_group;

-- Q9. Split customers into 3 value groups by total payments (top, middle, bottom).
-- Step 1: find the lowest and highest total paid by a customer (50.85 and 221.55).

with revenue as
(
select sum(amount) as rev, customer_id
from payment
group by customer_id
)
select min(rev),max(rev), customer_id
from revenue
group by customer_id
order by min(rev), max(rev);

-- Step 2: group the customers. Cut-offs: Low up to 100, Medium over 100 up to 150, High over 150.
-- Check: 204 + 349 + 46 = 599.
-- Finding: most customers are mid-value (Medium 349), and only 46 are High.

with pay as
(
select customer_id ,sum(amount) as paid
from payment
group by customer_id
)
select count(customer_id) as customers,
case when paid <=100 then 'Low'
when paid <=150 then 'Medium'
else 'High' end as total_group
from pay
group by total_group;

-- Q10. Average days between a customer's rentals.
-- Check: 599 rows, one per customer.
-- Finding: most customers rent every 2 to 4 days on average, and a minority average 8 to 13 days.

with previous_rental as
(
select customer_id, rental_date,
lag(rental_date) over (partition by customer_id order by rental_date )as prev_rental
from rental
)
select round(avg(datediff(rental_date, prev_rental)),2)as avg_gap_date ,customer_id
from previous_rental
group by customer_id;

-- D. FILMS AND PRICING

-- Q11. Top 3 films by revenue in each category.
-- Check: the revenue per film adds up to 67,406.56.

with top_film as
(
select c.category_id, f.title as title , f.film_id, sum(p.amount) as revenue
from film f
join film_category  c
on f.film_id = c.film_id
join inventory i
on f.film_id = i.film_id
join rental r
on i.inventory_id = r.inventory_id
join payment p
on r.rental_id = p.rental_id
group by c.category_id, f.title, f.film_id
),
ranked as
(
select revenue, title, category_id,
rank() over (partition by category_id  order by revenue desc) as rank_top_film
from top_film
)
select rank_top_film, category_id, title, revenue
from ranked
where  rank_top_film <=3
order by category_id,rank_top_film
;

-- Q12. Films that have copies in inventory but have never been rented.
-- Films rented at least once: 958.

select count(distinct(i.film_id)) as films_rented
from inventory i
join rental r
on i.inventory_id=r.inventory_id;

-- Films with copies in inventory: 958.
select count(distinct film_id)
from inventory;

-- Check: films with inventory minus films rented = 0, so the query below returns no rows.
-- Finding: every film with copies was rented at least once. 42 films have no copies in inventory at all.

select film_id,title
from film
where film_id in  ( select film_id from inventory)
and film_id not in (select i.film_id as films_rented
from inventory i
join rental r
on i.inventory_id=r.inventory_id);

-- Q13. Films whose replacement cost is above the average for their category.
-- Check: the category average is shown next to each film, and every row has a cost above it.
-- Example: the category 1 average is 20.91, and the films shown have costs of 25.99 to 29.99.

with replacement as
(
select  f.title, c.category_id, f.replacement_cost
from film_category c
join film f
on c.film_id= f.film_id),
average as
(
select title, category_id, replacement_cost,
avg(replacement_cost) over (partition by category_id) as category_avg
from replacement
)
select title, category_id, replacement_cost, category_avg
from average
where replacement_cost > category_avg
order by  category_id,replacement_cost desc;


-- E. DATA QUALITY AND OPERATIONS
-- Q14. Rentals with no payment, and payments with no rental.
-- Check: both queries return 0 rows.
-- Finding: the rental and payment tables reconcile exactly (16,044 rentals and 16,044 payments).
-- Payment ids run up to 16,049, so five ids are skipped in the numbering, which does not affect any total.

select r.rental_id
from rental r
left join payment p
on p.rental_id = r.rental_id
where p.payment_id is null ;

select p.amount, p.payment_id
from payment p
left join rental r
on p.rental_id=r.rental_id
where r.rental_id is null;

-- Q15. Late returns: rentals returned after the film's allowed rental_duration, by category,
-- plus rentals not yet returned.
-- Check: 8,592 on time + 7,269 late + 183 not returned = 16,044.
-- Finding: about 45% of rentals are returned late. Category 15 has the highest late share (about 50%)
-- and category 16 the lowest (about 36%). 183 rentals (about 1%) have not been returned.

with rental_return as
(
select f.rental_duration, c.category_id, f.film_id, f.title, r.rental_id, r.rental_date, r.return_date
from film f
 join film_category c
on f.film_id=c.film_id
 join inventory i
on c.film_id= i.film_id
 join rental r
on i.inventory_id =r.inventory_id),
return_durations as
(select film_id, category_id, rental_duration , return_date, rental_date,
datediff(return_date,rental_date) as late_return
from rental_return
)
select category_id,
case when return_date is null then 'not_returned'
when late_return > rental_duration then  'late'
else 'on time' end as status, count(*) as rental
from return_durations
group by category_id, status;