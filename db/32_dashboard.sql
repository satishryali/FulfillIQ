create or replace package fi_dashboard as
  function summary return clob;
end;
/
create or replace package body fi_dashboard as
  function summary return clob is
    v_result clob;
  begin
    with counts as (
      select count(*) total_orders,
        count(case when delivery_status in ('on_time', 'delayed') then 1 end) delivered,
        count(case when delivery_status = 'delayed' then 1 end) delayed,
        count(case when delivery_status = 'cancelled' then 1 end) cancelled,
        round(avg(delivery_days), 2) avg_days
      from fi_delivery_facts
    ), top_sellers as (
      select * from fi_seller_summary where order_count > 0
      order by revenue desc, seller_id fetch first 5 rows only
    ), worst_sellers as (
      select * from fi_seller_summary where delivered_orders > 0
      order by delayed_orders / delivered_orders desc, avg_delay desc, seller_id fetch first 5 rows only
    )
    select json_object(
      'totalOrders' value total_orders,
      'totalRevenue' value (select nvl(sum(payment_total), 0) from fi_order_payments),
      'deliveredOrders' value delivered, 'delayedOrders' value delayed,
      'cancelledOrders' value cancelled, 'averageDeliveryDays' value avg_days,
      'averageReviewScore' value (select round(avg(review_score), 2) from fi_reviews),
      'topSellers' value coalesce((
        select json_arrayagg(json_object('sellerId' value seller_id,
          'city' value seller_city, 'state' value seller_state, 'orderCount' value order_count, 'revenue' value revenue)
          order by revenue desc, seller_id returning clob) from top_sellers
      ), to_clob('[]')) format json,
      'worstSellers' value coalesce((
        select json_arrayagg(json_object('sellerId' value seller_id, 'city' value seller_city,
          'state' value seller_state, 'orderCount' value order_count, 'delayedOrders' value delayed_orders,
          'deliveredOrders' value delivered_orders, 'averageDelayDays' value avg_delay)
          order by delayed_orders / delivered_orders desc, avg_delay desc, seller_id returning clob) from worst_sellers
      ), to_clob('[]')) format json returning clob)
    into v_result from counts;
    return v_result;
  end;
end;
/
