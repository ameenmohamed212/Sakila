use sakila ;

# Window Function Questions 

				# calculate the running total of payments For each customer  
select  c.customer_id,p.amount,p.payment_date ,
row_number ()over ( partition by customer_id order by payment_date asc) as ranking ,
sum(amount) over (partition by Customer_id order by Payment_Date) as running_total
from customer c
inner join payment p on c.customer_id=p.customer_id ;

				# Rank films according to their rental rate
select f.film_id ,f.rental_rate,
rank()over (order by f.rental_rate)as ranking 
from film f ;

					# find each film’s rental duration along with the average rental duration of all films 
select f.film_id, DATEDIFF(return_date, rental_date) as rental_duration, 
avg(rental_duration) over() as avg_rental_duration
from film f 
inner join  inventory i on f.film_id=i.film_id 
inner join rental r on i.inventory_id=r.inventory_id ;

					#For each store, find the top 3 customers by total amount spent
select c.customer_id ,s.store_id,sum(p.amount) as total_amount,
row_number() over (partition by s.store_id order by sum(p.amount) desc) as ranking
from store s 
inner join customer  c on s.store_id =c.store_id
inner join payment p on c.customer_id=p.customer_id 
group by s.store_id, c.customer_id limit 3;

					# Show each actor and the number of films they acted in, and include a percent contribution column 
select fa.actor_id ,count(f.film_id)as total_film,
count(f.film_id) * 100.0 / sum(count(f.film_id)) over() as percent_contribution
from film f 
inner join film_actor fa on f.film_id=fa.film_id
group by  fa.actor_id ;

# viwes Questions

					# view that shows each film along with: (category, rental rate, replacement cost)
create view films as
select f.title ,c.name ,f.rental_rate, f.replacement_cost 
from film f 
inner join film_category fc on f.film_id=fc.film_id
inner join category c on fc.category_id=c.category_id;
select * from films;

					# view that displays customer_full_name, email, and active status.
create view customersss as 
select concat(first_name,' ',last_name)as full_name , email , active 
from customer;
select *from  customersss ;

					# view summarizing total revenue per store.
create view store_rev as
select s.store_id ,sum(p.amount) as total_rev
from store s 
inner join staff sf on s.store_id=sf.store_id
inner join payment p on sf.staff_id=p.staff_id
group by s.store_id;
select * from store_rev ;

					# view that returns each staff member and their total amount collected in payments.
create view staff_co as
 select s.staff_id , sum(p.amount) as total_col 
 from staff s
 inner join payment p on s.staff_id=p.staff_id
 group by s.staff_id ;
 select*from staff_co ;
 
					# view that consolidates film info with actor names (film → actor list).
 create view film_Act as
 select f.title, group_concat(concat(first_name, ' ', last_name) SEPARATOR ', ')as actors 
 from film f 
 inner join film_actor fc on  f.film_id=fc.film_id
 inner join actor a on fc.actor_id=a.actor_id  
 group by f.title ;
 select * from film_Act ;
 # drop view if exists film_Act ;
 
 
 # Materialized Views 
 
					# materialized view storing monthly revenue (year, month, total amount).
create table monthly_rev
select sum(amount) as total,month(payment_date) as month , year(payment_date) as year 
from payment
 group by month(payment_date) ,year(payment_date) ; 
 select * from monthly_rev ;

					# materialized view showing film popularity (film_id, number of rentals).
create table film_popularity  
select f.film_id , count(r.rental_id)as total_rental 
from film f 
inner join inventory i on f.film_id=i.film_id 
inner join rental r on i.inventory_id=r.inventory_id
group by f.film_id 
order by total_rental desc;
select*from film_popularity  ;

						# materialized view summarizing customer lifetime value (total rentals + total payments).
create table customer_lifetime_value
select c.customer_id,count(r.rental_id)as total_rentals, sum(p.amount)as total_payments 
from customer c
inner join rental r on c.customer_id = r.customer_id
inner join payment p on r.rental_id= p.rental_id
group by c.customer_id ;
select * from customer_lifetime_value ;

					# materialized view that stores most active customers per store.
create table most_active_customers 
select c.customer_id , s.store_id, count(r.rental_id) as total_rental
from store s 
inner join customer c on s.store_id=c.store_id
inner join rental r on c.customer_id=r.customer_id
group by c.customer_id 
order by total_rental desc limit 10 ;
select*from mmost_active_customers ;

				# Refresh the materialized view that stores top 10 most-rented films. 
create table top_10_most_rented_films as
select f.film_id, f.title, count(r.rental_id) as total_rentals
from film f
join inventory i on f.film_id = i.film_id
join rental r on i.inventory_id = r.inventory_id
group by f.film_id, f.title
order by total_rentals desc
limit 10;
truncate table top_10_most_rented_films;
insert into top_10_most_rented_films (film_id, title, total_rentals)
select f.film_id, f.title, count(r.rental_id) as total_rentals
from film f
join inventory i on f.film_id = i.film_id
join rental r on i.inventory_id = r.inventory_id
group by f.film_id, f.title
order by total_rentals desc
limit 10;


# Stored Procedures
					# stored procedure that takes a customer_id and returns all their rental history.
delimiter  //
create procedure get_rental_history (in customer_id int )
begin 
select f.title , r.rental_id ,r.rental_date,r.return_date , p.amount
from film f 
inner join inventory i on f.film_id = i.film_id
inner join rental r on i.inventory_id = r.inventory_id
inner join payment p on r.rental_id =p.rental_id
where r.customer_id = customer_id
order by r.rental_date desc;
end //
delimiter ;
call get_rental_history (59);

				#stored procedure that accepts a film_id and returns: ( film title, category,rental rate,number of rentals)
delimiter  //
create procedure get_film_detailss (in film_id int )
begin 
select  f.title ,c.name , f.rental_rate, count(r.rental_id) as number_rentals 
from category c
inner join film_category fc on c.category_id =fc.category_id
inner join film f on fc.film_id=f.film_id
inner join inventory i on f.film_id = i.film_id
inner join rental r on i.inventory_id = r.inventory_id
where f.film_id=film_id
group by f.film_id, f.title, c.name, f.rental_rate;
end //
delimiter ;
call get_film_detailss(5);

					# insert a new film into the film table (simplified insertion).
delimiter  //

create procedure insert_new_filmsss (in x_title varchar(255))
begin
    insert into film (title,language_id)
    values (x_title,1);
    end //
delimiter ;
call insert_new_filmsss ('mon');
 
						# return the total revenue between two dates (input: start_date,end_date).
delimiter  //
create procedure total_revvvv (in x_start_date date, in x_end_date date )
begin 
select sum(p.amount) as total_amount from
payment p 
 where payment_date >= x_start_date
and payment_date <= x_end_date;
end //
delimiter ;
call total_revv('2005-05-25', '2005-06-15');

						# updates a customer’s active status (active/inactive).
delimiter  //
create procedure update_statues (in x_customer_id int , in statues_value boolean )
begin 
update customer 
set active = statues_value 
where customer_id= x_customer_id ;
end //
delimiter ;
CALL update_statues(15, 1);

#Subquery Questions 

					#Find the customers who have rented more films than the average number of rentals per customer.
select customer_id
from rental
group by customer_id
having count(rental_id) > 
(select avg(rental_count)
from ( select count(rental_id) as rental_count
from rental
group by customer_id
) t
);
					#List the films with a rental rate higher than the average rental rate of all films.
select film_id ,rental_rate
from film
where rental_rate >( select avg(rental_rate) from film);

					#Return all films that were never rented.
select film_id
from inventory 
where inventory_id not in (select inventory_id from rental);

					#Find the top 5 customers in terms of total amount spent.
select customer_id
from (
select customer_id, sum(amount) as total_spent
from payment
group by customer_id
order by total_spent desc limit 5
) as t;

			#Show the staff members whose total payment amount is greater than any customer’s total payments.
select staff_id , sum(amount)
from payment 
group by staff_id
having sum(amount) > (
select max(total_cust)
    from (select sum(amount)as total_cust from payment 
group by customer_id )as t);

#CTE (Common Table Expression)

					# calculate the total payments per customer, then filter only customers with more than $100 spent.
with total_payments_per_customer as (
select customer_id, sum(amount) as total_amount
from payment
group by customer_id)
select customer_id , total_amount
from total_payments_per_customer
where total_amount> 100;

					# compute total rentals per film, then return films with more than 50 rentals.
with total_rentals_per_film as (
select i.film_id, count(r.rental_id) as total_rental
from rental r
inner join inventory i on r.inventory_id = i.inventory_id
group by i.film_id
)
select f.title, t.total_rental
from total_rentals_per_film t
inner join film f on t.film_id = f.film_id
where t.total_rental > 50
order by t.total_rental desc;

					# recursive CTE to generate numbers from 1 to 10.
with numbers_cte (num) as (
    select 1
    union all
    select num + 1
    from numbers_cte
    where num < 10  
)
select *
from numbers_cte;

						#Find the average payment per staff member, then compare each staff member to this average.
with staff_totals as (
select staff_id,sum(amount) as total_amount
    from payment
    group by staff_id
),
avg_payment as (
    select avg(total_amount) as avg_per_staff
    from staff_totals
)
select s.staff_id,s.first_name,s.last_name,st.total_amount,a.avg_per_staff,
case
when st.total_amount > a.avg_per_staff then 'above average'
when st.total_amount < a.avg_per_staff then 'below average'
else 'equal to average'
end as comparison
from staff_totals st
join avg_payment a
join staff s on s.staff_id = st.staff_id;

				# return the top 5 most-rented categories and their rental counts.
with category_rentals as (
    select c.category_id, c.name as category_name,
        count(r.rental_id) as rental_count
    from category c
    join film_category fc on c.category_id = fc.category_id
    join inventory i on fc.film_id = i.film_id
    join rental r on i.inventory_id = r.inventory_id
    group by c.category_id, c.name
),
top_categories as (
    select * from category_rentals
    order by rental_count desc
    limit 5
)
select * from top_categories;
