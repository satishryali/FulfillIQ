create or replace view fi_item_categories as
select i.order_id, i.product_id, i.price, i.freight_value,
  coalesce(c.product_category_name_english, p.product_category_name, 'Uncategorized') as category
from fi_items i join fi_products p on p.product_id = i.product_id
left join fi_categories c on c.product_category_name = p.product_category_name;

create or replace package fi_product_metrics as
  function categories return clob;
end;
/
create or replace package body fi_product_metrics as
  function categories return clob is
    v_result clob;
  begin
    with category_totals as (
      select category, count(*) units, sum(price) revenue, sum(freight_value) freight,
        round(avg(r.review_score), 2) review_score
      from fi_item_categories i left join fi_order_reviews r on r.order_id = i.order_id
      group by category
    ), month_totals as (
      select to_char(o.order_purchase_timestamp, 'YYYY-MM') revenue_month, sum(i.price) revenue
      from fi_items i join fi_orders o on o.order_id = i.order_id
      group by to_char(o.order_purchase_timestamp, 'YYYY-MM')
    ), top_products as (
      select product_id, category, count(*) units, sum(price) revenue
      from fi_item_categories group by product_id, category
      order by revenue desc, product_id fetch first 12 rows only
    )
    select json_object(
      'freightPercentage' value (select round(100 * sum(freight) / nullif(sum(revenue + freight), 0), 2)
        from category_totals),
      'categories' value coalesce((
        select json_arrayagg(json_object('category' value category, 'units' value units,
          'revenue' value revenue, 'averageReviewScore' value review_score,
          'freightPercentage' value round(100 * freight / nullif(revenue + freight, 0), 2))
          order by revenue desc, category returning clob) from category_totals
      ), to_clob('[]')) format json,
      'monthlyRevenue' value coalesce((
        select json_arrayagg(json_object('month' value revenue_month, 'revenue' value revenue)
          order by revenue_month returning clob) from month_totals
      ), to_clob('[]')) format json,
      'topProducts' value coalesce((
        select json_arrayagg(json_object('productId' value product_id, 'category' value category,
          'units' value units, 'revenue' value revenue) order by revenue desc, product_id returning clob)
        from top_products
      ), to_clob('[]')) format json returning clob)
    into v_result from dual;
    return v_result;
  end;
end;
/
