create or replace package fi_dedup as
  procedure publish_batch(p_load varchar2);
end;
/
create or replace package body fi_dedup as
  procedure publish_batch(p_load varchar2) is
  begin
    delete from fi_delivery_facts;
    delete from fi_date_dim;
    delete from fi_reviews;
    delete from fi_payments;
    delete from fi_items;
    delete from fi_orders;
    delete from fi_geolocation;
    delete from fi_products;
    delete from fi_sellers;
    delete from fi_customers;
    delete from fi_categories;
    for r in (
      select s.source_row from (
        select source_row, row_number() over (partition by product_category_name order by source_row desc) occurrence
        from stg_categories where load_id = p_load
      ) s where s.occurrence > 1
    ) loop
      insert into fi_rejected (load_id, dataset, source_row, reason)
        values (p_load, 'categories', r.source_row, 'Duplicate key');
    end loop;
    insert into fi_categories (product_category_name, product_category_name_english)
      select product_category_name, product_category_name_english from stg_categories s where load_id = p_load
        and not exists (select 1 from fi_rejected r where r.load_id = p_load and r.dataset = 'categories' and r.source_row = s.source_row);
    for r in (
      select s.source_row from (
        select source_row, row_number() over (partition by customer_id order by source_row desc) occurrence
        from stg_customers where load_id = p_load
      ) s where s.occurrence > 1
    ) loop
      insert into fi_rejected (load_id, dataset, source_row, reason)
        values (p_load, 'customers', r.source_row, 'Duplicate key');
    end loop;
    insert into fi_customers (customer_id, customer_unique_id, customer_zip_code_prefix, customer_city, customer_state)
      select customer_id, customer_unique_id, customer_zip_code_prefix, customer_city, customer_state from stg_customers s where load_id = p_load
        and not exists (select 1 from fi_rejected r where r.load_id = p_load and r.dataset = 'customers' and r.source_row = s.source_row);
    for r in (
      select s.source_row from (
        select source_row, row_number() over (partition by seller_id order by source_row desc) occurrence
        from stg_sellers where load_id = p_load
      ) s where s.occurrence > 1
    ) loop
      insert into fi_rejected (load_id, dataset, source_row, reason)
        values (p_load, 'sellers', r.source_row, 'Duplicate key');
    end loop;
    insert into fi_sellers (seller_id, seller_zip_code_prefix, seller_city, seller_state)
      select seller_id, seller_zip_code_prefix, seller_city, seller_state from stg_sellers s where load_id = p_load
        and not exists (select 1 from fi_rejected r where r.load_id = p_load and r.dataset = 'sellers' and r.source_row = s.source_row);
    for r in (
      select s.source_row from (
        select source_row, row_number() over (partition by product_id order by source_row desc) occurrence
        from stg_products where load_id = p_load
      ) s where s.occurrence > 1
    ) loop
      insert into fi_rejected (load_id, dataset, source_row, reason)
        values (p_load, 'products', r.source_row, 'Duplicate key');
    end loop;
    insert into fi_products (product_id, product_category_name, product_name_lenght, product_description_lenght, product_photos_qty, product_weight_g, product_length_cm, product_height_cm, product_width_cm)
      select product_id, product_category_name, product_name_lenght, product_description_lenght, product_photos_qty, product_weight_g, product_length_cm, product_height_cm, product_width_cm from stg_products s where load_id = p_load
        and not exists (select 1 from fi_rejected r where r.load_id = p_load and r.dataset = 'products' and r.source_row = s.source_row);
    for r in (
      select s.source_row from (
        select source_row, row_number() over (partition by geolocation_zip_code_prefix, geolocation_lat, geolocation_lng, geolocation_city, geolocation_state order by source_row desc) occurrence
        from stg_geolocation where load_id = p_load
      ) s where s.occurrence > 1
    ) loop
      insert into fi_rejected (load_id, dataset, source_row, reason)
        values (p_load, 'geolocation', r.source_row, 'Duplicate key');
    end loop;
    insert into fi_geolocation (geolocation_zip_code_prefix, geolocation_lat, geolocation_lng, geolocation_city, geolocation_state)
      select geolocation_zip_code_prefix, geolocation_lat, geolocation_lng, geolocation_city, geolocation_state from stg_geolocation s where load_id = p_load
        and not exists (select 1 from fi_rejected r where r.load_id = p_load and r.dataset = 'geolocation' and r.source_row = s.source_row);
    for r in (
      select s.source_row from (
        select source_row, row_number() over (partition by order_id order by source_row desc) occurrence
        from stg_orders where load_id = p_load
      ) s where s.occurrence > 1
    ) loop
      insert into fi_rejected (load_id, dataset, source_row, reason)
        values (p_load, 'orders', r.source_row, 'Duplicate key');
    end loop;
    insert into fi_rejected (load_id, dataset, source_row, reason)
      select load_id, 'orders', source_row, 'Missing parent key' from stg_orders s
      where load_id = p_load and (not exists (select 1 from fi_customers p where p.customer_id = s.customer_id))
        and not exists (select 1 from fi_rejected r where r.load_id = p_load and r.dataset = 'orders' and r.source_row = s.source_row);
    insert into fi_orders (order_id, customer_id, order_status, order_purchase_timestamp, order_approved_at, order_delivered_carrier_date, order_delivered_customer_date, order_estimated_delivery_date)
      select order_id, customer_id, order_status, order_purchase_timestamp, order_approved_at, order_delivered_carrier_date, order_delivered_customer_date, order_estimated_delivery_date from stg_orders s where load_id = p_load
        and not exists (select 1 from fi_rejected r where r.load_id = p_load and r.dataset = 'orders' and r.source_row = s.source_row);
    for r in (
      select s.source_row from (
        select source_row, row_number() over (partition by order_id, order_item_id order by source_row desc) occurrence
        from stg_items where load_id = p_load
      ) s where s.occurrence > 1
    ) loop
      insert into fi_rejected (load_id, dataset, source_row, reason)
        values (p_load, 'items', r.source_row, 'Duplicate key');
    end loop;
    insert into fi_rejected (load_id, dataset, source_row, reason)
      select load_id, 'items', source_row, 'Missing parent key' from stg_items s
      where load_id = p_load and (not exists (select 1 from fi_orders p where p.order_id = s.order_id) or not exists (select 1 from fi_sellers p where p.seller_id = s.seller_id) or not exists (select 1 from fi_products p where p.product_id = s.product_id))
        and not exists (select 1 from fi_rejected r where r.load_id = p_load and r.dataset = 'items' and r.source_row = s.source_row);
    insert into fi_items (order_id, order_item_id, product_id, seller_id, shipping_limit_date, price, freight_value)
      select order_id, order_item_id, product_id, seller_id, shipping_limit_date, price, freight_value from stg_items s where load_id = p_load
        and not exists (select 1 from fi_rejected r where r.load_id = p_load and r.dataset = 'items' and r.source_row = s.source_row);
    for r in (
      select s.source_row from (
        select source_row, row_number() over (partition by order_id, payment_sequential order by source_row desc) occurrence
        from stg_payments where load_id = p_load
      ) s where s.occurrence > 1
    ) loop
      insert into fi_rejected (load_id, dataset, source_row, reason)
        values (p_load, 'payments', r.source_row, 'Duplicate key');
    end loop;
    insert into fi_rejected (load_id, dataset, source_row, reason)
      select load_id, 'payments', source_row, 'Missing parent key' from stg_payments s
      where load_id = p_load and (not exists (select 1 from fi_orders p where p.order_id = s.order_id))
        and not exists (select 1 from fi_rejected r where r.load_id = p_load and r.dataset = 'payments' and r.source_row = s.source_row);
    insert into fi_payments (order_id, payment_sequential, payment_type, payment_installments, payment_value)
      select order_id, payment_sequential, payment_type, payment_installments, payment_value from stg_payments s where load_id = p_load
        and not exists (select 1 from fi_rejected r where r.load_id = p_load and r.dataset = 'payments' and r.source_row = s.source_row);
    for r in (
      select s.source_row from (
        select source_row, row_number() over (partition by order_id, review_id order by source_row desc) occurrence
        from stg_reviews where load_id = p_load
      ) s where s.occurrence > 1
    ) loop
      insert into fi_rejected (load_id, dataset, source_row, reason)
        values (p_load, 'reviews', r.source_row, 'Duplicate key');
    end loop;
    insert into fi_rejected (load_id, dataset, source_row, reason)
      select load_id, 'reviews', source_row, 'Missing parent key' from stg_reviews s
      where load_id = p_load and (not exists (select 1 from fi_orders p where p.order_id = s.order_id))
        and not exists (select 1 from fi_rejected r where r.load_id = p_load and r.dataset = 'reviews' and r.source_row = s.source_row);
    insert into fi_reviews (review_id, order_id, review_score, review_comment_title, review_comment_message, review_creation_date, review_answer_timestamp)
      select review_id, order_id, review_score, review_comment_title, review_comment_message, review_creation_date, review_answer_timestamp from stg_reviews s where load_id = p_load
        and not exists (select 1 from fi_rejected r where r.load_id = p_load and r.dataset = 'reviews' and r.source_row = s.source_row);
  end;
end;
/
