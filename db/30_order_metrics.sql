create or replace package fi_order_metrics as
  function search_orders(p_order_id varchar2, p_customer_id varchar2, p_seller_id varchar2,
    p_status varchar2, p_from varchar2, p_to varchar2, p_delivery varchar2,
    p_page number, p_page_size number) return clob;
  function order_detail(p_order_id varchar2) return clob;
end;
/
create or replace package body fi_order_metrics as
  function search_orders(p_order_id varchar2, p_customer_id varchar2, p_seller_id varchar2,
    p_status varchar2, p_from varchar2, p_to varchar2, p_delivery varchar2,
    p_page number, p_page_size number) return clob is
    v_result clob;
    v_offset number := (p_page - 1) * p_page_size;
  begin
    with filtered as (
      select o.order_id, o.customer_id, o.order_status, o.order_purchase_timestamp,
        f.delivery_status, p.payment_total
      from fi_orders o
      join fi_delivery_facts f on f.order_id = o.order_id
      left join fi_order_payments p on p.order_id = o.order_id
      where (p_order_id is null or o.order_id = p_order_id)
        and (p_customer_id is null or o.customer_id = p_customer_id)
        and (p_seller_id is null or exists (
          select 1 from fi_items i where i.order_id = o.order_id and i.seller_id = p_seller_id))
        and (p_status is null or o.order_status = p_status)
        and (p_from is null or trunc(o.order_purchase_timestamp) >= to_date(p_from, 'FXYYYY-MM-DD'))
        and (p_to is null or trunc(o.order_purchase_timestamp) <= to_date(p_to, 'FXYYYY-MM-DD'))
        and (p_delivery is null or f.delivery_status = p_delivery)
    ), page_rows as (
      select * from filtered order by order_purchase_timestamp desc, order_id
      offset v_offset rows fetch next p_page_size rows only
    )
    select json_object('page' value p_page, 'pageSize' value p_page_size,
      'total' value (select count(*) from filtered),
      'orders' value coalesce((
        select json_arrayagg(json_object(
          'orderId' value order_id, 'customerId' value customer_id,
          'status' value order_status, 'purchasedAt' value order_purchase_timestamp,
          'deliveryStatus' value delivery_status, 'paymentTotal' value nvl(payment_total, 0))
          order by order_purchase_timestamp desc, order_id returning clob) from page_rows
      ), to_clob('[]')) format json returning clob) into v_result from dual;
    return v_result;
  end;

  function order_detail(p_order_id varchar2) return clob is
    v_result clob;
  begin
    select json_object(
      'orderId' value o.order_id, 'status' value o.order_status,
      'deliveryStatus' value f.delivery_status, 'purchasedAt' value o.order_purchase_timestamp,
      'approvedAt' value o.order_approved_at, 'carrierPickupAt' value o.order_delivered_carrier_date,
      'deliveredAt' value o.order_delivered_customer_date, 'estimatedAt' value o.order_estimated_delivery_date,
      'customer' value json_object('id' value c.customer_id, 'uniqueId' value c.customer_unique_id,
        'zip' value c.customer_zip_code_prefix, 'city' value c.customer_city, 'state' value c.customer_state),
      'sellers' value coalesce((
        select json_arrayagg(json_object('id' value s.seller_id, 'zip' value s.seller_zip_code_prefix,
          'city' value s.seller_city, 'state' value s.seller_state)
          order by s.seller_id returning clob)
        from fi_sellers s where exists (select 1 from fi_items i where i.order_id = o.order_id and i.seller_id = s.seller_id)
      ), to_clob('[]')) format json,
      'items' value coalesce((
        select json_arrayagg(json_object('itemId' value i.order_item_id, 'productId' value i.product_id,
          'sellerId' value i.seller_id, 'category' value coalesce(t.product_category_name_english, p.product_category_name),
          'shippingLimitAt' value i.shipping_limit_date, 'price' value i.price, 'freight' value i.freight_value)
          order by i.order_item_id returning clob)
        from fi_items i join fi_products p on p.product_id = i.product_id
        left join fi_categories t on t.product_category_name = p.product_category_name
        where i.order_id = o.order_id
      ), to_clob('[]')) format json,
      'payments' value coalesce((
        select json_arrayagg(json_object('sequence' value payment_sequential, 'type' value payment_type,
          'installments' value payment_installments, 'value' value payment_value)
          order by payment_sequential returning clob) from fi_payments p where p.order_id = o.order_id
      ), to_clob('[]')) format json,
      'reviews' value coalesce((
        select json_arrayagg(json_object('id' value review_id, 'score' value review_score,
          'title' value review_comment_title, 'message' value review_comment_message,
          'createdAt' value review_creation_date, 'answeredAt' value review_answer_timestamp returning clob)
          order by review_creation_date, review_id returning clob)
        from fi_reviews r where r.order_id = o.order_id
      ), to_clob('[]')) format json returning clob)
    into v_result
    from fi_orders o join fi_customers c on c.customer_id = o.customer_id
    join fi_delivery_facts f on f.order_id = o.order_id
    where o.order_id = p_order_id;
    return v_result;
  exception when no_data_found then return null;
  end;
end;
/
