create or replace view fi_seller_orders as
select i.seller_id, i.order_id, sum(i.price) as revenue, sum(i.freight_value) as freight
from fi_items i
group by i.seller_id, i.order_id;

create or replace view fi_seller_summary as
select s.seller_id, s.seller_city, s.seller_state, count(i.order_id) as order_count,
  nvl(sum(i.revenue), 0) as revenue, nvl(sum(i.freight), 0) as freight,
  sum(case when f.delivery_status = 'delayed' then 1 else 0 end) as delayed_orders,
  sum(case when f.delivery_status in ('delayed', 'on_time') then 1 else 0 end) as delivered_orders,
  round(avg(f.delay_days), 2) as avg_delay,
  round(avg(r.review_score), 2) as avg_review,
  round(100 * sum(case when f.delivery_status = 'cancelled' then 1 else 0 end) /
    nullif(count(i.order_id), 0), 2) as cancellation_rate
from fi_sellers s
left join fi_seller_orders i on i.seller_id = s.seller_id
left join fi_delivery_facts f on f.order_id = i.order_id
left join fi_order_reviews r on r.order_id = i.order_id
group by s.seller_id, s.seller_city, s.seller_state;

create or replace package fi_seller_metrics as
  function performance(p_page number, p_page_size number) return clob;
end;
/
create or replace package body fi_seller_metrics as
  function performance(p_page number, p_page_size number) return clob is
    v_result clob;
    v_offset number := (p_page - 1) * p_page_size;
  begin
    select json_object('page' value p_page, 'pageSize' value p_page_size,
      'total' value (select count(*) from fi_sellers),
      'sellers' value coalesce((
        select json_arrayagg(json_object(
          'sellerId' value seller_id, 'city' value seller_city, 'state' value seller_state,
          'orderCount' value order_count, 'revenue' value revenue, 'freight' value freight,
          'averageDelayDays' value avg_delay, 'averageReviewScore' value avg_review,
          'cancellationRate' value cancellation_rate)
          order by revenue desc, seller_id returning clob)
        from (select * from fi_seller_summary order by revenue desc, seller_id
          offset v_offset rows fetch next p_page_size rows only)
      ), to_clob('[]')) format json returning clob)
    into v_result from dual;
    return v_result;
  end;
end;
/
