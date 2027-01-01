create table fi_date_dim (
  calendar_date date primary key,
  calendar_year number(4) not null,
  calendar_month number(2) not null,
  iso_week number(2) not null
);

create table fi_delivery_facts (
  order_id varchar2(32 char) primary key references fi_orders(order_id),
  delivery_status varchar2(16) not null check (delivery_status in ('on_time','delayed','pending','cancelled')),
  delivery_days number,
  delay_days number
);

create index fi_orders_purchase_ix on fi_orders(order_purchase_timestamp);
create index fi_orders_customer_ix on fi_orders(customer_id);
create index fi_items_seller_ix on fi_items(seller_id, order_id);
create index fi_items_product_ix on fi_items(product_id);
create index fi_reviews_order_ix on fi_reviews(order_id);

create or replace view fi_order_reviews as
select order_id, avg(review_score) as review_score
from fi_reviews
group by order_id;

create or replace view fi_order_payments as
select order_id, sum(payment_value) as payment_total
from fi_payments
group by order_id;

create or replace package fi_delivery_sla as
  procedure refresh_facts;
end;
/
create or replace package body fi_delivery_sla as
  procedure refresh_facts is
  begin
    insert into fi_delivery_facts (order_id, delivery_status, delivery_days, delay_days)
    select order_id,
      case when order_status in ('canceled', 'unavailable') then 'cancelled'
           when order_delivered_customer_date is null then 'pending'
           when trunc(order_delivered_customer_date) > trunc(order_estimated_delivery_date) then 'delayed'
           else 'on_time' end,
      order_delivered_customer_date - order_purchase_timestamp,
      greatest(trunc(order_delivered_customer_date) - trunc(order_estimated_delivery_date), 0)
    from fi_orders;

    insert into fi_date_dim (calendar_date, calendar_year, calendar_month, iso_week)
    with bounds as (
      select trunc(min(order_purchase_timestamp)) as first_day,
             trunc(max(greatest(order_purchase_timestamp, order_estimated_delivery_date,
                   nvl(order_delivered_customer_date, order_purchase_timestamp)))) as last_day
      from fi_orders
    ), calendar as (
      select first_day + level - 1 as day
      from bounds
      connect by level <= last_day - first_day + 1
    )
    select day, extract(year from day), extract(month from day), to_number(to_char(day, 'IW'))
    from calendar where day is not null;
  end;
end;
/
