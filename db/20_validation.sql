create or replace view stg_categories_checked as
with typed as (
  select r.load_id, r.source_row,
    cast(case when length(trim(r.product_category_name)) <= 150 then trim(r.product_category_name) end as varchar2(150 char)) product_category_name,
    cast(case when length(trim(r.product_category_name_english)) <= 150 then trim(r.product_category_name_english) end as varchar2(150 char)) product_category_name_english
  from raw_categories r
)
select t.*,
  case when t.product_category_name is null
    or t.product_category_name_english is null then 'Missing or invalid field'
  end validation_error
from typed t join raw_categories r on r.load_id = t.load_id and r.source_row = t.source_row;

create or replace view stg_customers_checked as
with typed as (
  select r.load_id, r.source_row,
    cast(case when length(trim(r.customer_id)) <= 32 then trim(r.customer_id) end as varchar2(32 char)) customer_id,
    cast(case when length(trim(r.customer_unique_id)) <= 32 then trim(r.customer_unique_id) end as varchar2(32 char)) customer_unique_id,
    cast(case when length(trim(r.customer_zip_code_prefix)) <= 5 then trim(r.customer_zip_code_prefix) end as varchar2(5 char)) customer_zip_code_prefix,
    cast(case when length(trim(r.customer_city)) <= 150 then trim(r.customer_city) end as varchar2(150 char)) customer_city,
    cast(case when length(trim(r.customer_state)) <= 2 then trim(r.customer_state) end as varchar2(2 char)) customer_state
  from raw_customers r
)
select t.*,
  case when t.customer_id is null
    or t.customer_unique_id is null
    or t.customer_zip_code_prefix is null
    or t.customer_city is null
    or t.customer_state is null then 'Missing or invalid field'
  end validation_error
from typed t join raw_customers r on r.load_id = t.load_id and r.source_row = t.source_row;

create or replace view stg_sellers_checked as
with typed as (
  select r.load_id, r.source_row,
    cast(case when length(trim(r.seller_id)) <= 32 then trim(r.seller_id) end as varchar2(32 char)) seller_id,
    cast(case when length(trim(r.seller_zip_code_prefix)) <= 5 then trim(r.seller_zip_code_prefix) end as varchar2(5 char)) seller_zip_code_prefix,
    cast(case when length(trim(r.seller_city)) <= 150 then trim(r.seller_city) end as varchar2(150 char)) seller_city,
    cast(case when length(trim(r.seller_state)) <= 2 then trim(r.seller_state) end as varchar2(2 char)) seller_state
  from raw_sellers r
)
select t.*,
  case when t.seller_id is null
    or t.seller_zip_code_prefix is null
    or t.seller_city is null
    or t.seller_state is null then 'Missing or invalid field'
  end validation_error
from typed t join raw_sellers r on r.load_id = t.load_id and r.source_row = t.source_row;

create or replace view stg_products_checked as
with typed as (
  select r.load_id, r.source_row,
    cast(case when length(trim(r.product_id)) <= 32 then trim(r.product_id) end as varchar2(32 char)) product_id,
    cast(case when length(trim(r.product_category_name)) <= 150 then trim(r.product_category_name) end as varchar2(150 char)) product_category_name,
    case when regexp_like(trim(r.product_name_lenght), '^[+-]?[0-9]+([.][0-9]+)?$') then to_number(trim(r.product_name_lenght) default null on conversion error, '99999999999999999999D999999999999999999', 'NLS_NUMERIC_CHARACTERS=''.,''') end product_name_lenght,
    case when regexp_like(trim(r.product_description_lenght), '^[+-]?[0-9]+([.][0-9]+)?$') then to_number(trim(r.product_description_lenght) default null on conversion error, '99999999999999999999D999999999999999999', 'NLS_NUMERIC_CHARACTERS=''.,''') end product_description_lenght,
    case when regexp_like(trim(r.product_photos_qty), '^[+-]?[0-9]+([.][0-9]+)?$') then to_number(trim(r.product_photos_qty) default null on conversion error, '99999999999999999999D999999999999999999', 'NLS_NUMERIC_CHARACTERS=''.,''') end product_photos_qty,
    case when regexp_like(trim(r.product_weight_g), '^[+-]?[0-9]+([.][0-9]+)?$') then to_number(trim(r.product_weight_g) default null on conversion error, '99999999999999999999D999999999999999999', 'NLS_NUMERIC_CHARACTERS=''.,''') end product_weight_g,
    case when regexp_like(trim(r.product_length_cm), '^[+-]?[0-9]+([.][0-9]+)?$') then to_number(trim(r.product_length_cm) default null on conversion error, '99999999999999999999D999999999999999999', 'NLS_NUMERIC_CHARACTERS=''.,''') end product_length_cm,
    case when regexp_like(trim(r.product_height_cm), '^[+-]?[0-9]+([.][0-9]+)?$') then to_number(trim(r.product_height_cm) default null on conversion error, '99999999999999999999D999999999999999999', 'NLS_NUMERIC_CHARACTERS=''.,''') end product_height_cm,
    case when regexp_like(trim(r.product_width_cm), '^[+-]?[0-9]+([.][0-9]+)?$') then to_number(trim(r.product_width_cm) default null on conversion error, '99999999999999999999D999999999999999999', 'NLS_NUMERIC_CHARACTERS=''.,''') end product_width_cm
  from raw_products r
)
select t.*,
  case when t.product_id is null
    or (t.product_category_name is null and trim(r.product_category_name) is not null)
    or (t.product_name_lenght is null and trim(r.product_name_lenght) is not null)
    or (t.product_description_lenght is null and trim(r.product_description_lenght) is not null)
    or (t.product_photos_qty is null and trim(r.product_photos_qty) is not null)
    or (t.product_weight_g is null and trim(r.product_weight_g) is not null)
    or (t.product_length_cm is null and trim(r.product_length_cm) is not null)
    or (t.product_height_cm is null and trim(r.product_height_cm) is not null)
    or (t.product_width_cm is null and trim(r.product_width_cm) is not null) then 'Missing or invalid field'
  end validation_error
from typed t join raw_products r on r.load_id = t.load_id and r.source_row = t.source_row;

create or replace view stg_geolocation_checked as
with typed as (
  select r.load_id, r.source_row,
    cast(case when length(trim(r.geolocation_zip_code_prefix)) <= 5 then trim(r.geolocation_zip_code_prefix) end as varchar2(5 char)) geolocation_zip_code_prefix,
    case when regexp_like(trim(r.geolocation_lat), '^[+-]?[0-9]+([.][0-9]+)?$') then to_number(trim(r.geolocation_lat) default null on conversion error, '99999999999999999999D999999999999999999', 'NLS_NUMERIC_CHARACTERS=''.,''') end geolocation_lat,
    case when regexp_like(trim(r.geolocation_lng), '^[+-]?[0-9]+([.][0-9]+)?$') then to_number(trim(r.geolocation_lng) default null on conversion error, '99999999999999999999D999999999999999999', 'NLS_NUMERIC_CHARACTERS=''.,''') end geolocation_lng,
    cast(case when length(trim(r.geolocation_city)) <= 150 then trim(r.geolocation_city) end as varchar2(150 char)) geolocation_city,
    cast(case when length(trim(r.geolocation_state)) <= 2 then trim(r.geolocation_state) end as varchar2(2 char)) geolocation_state
  from raw_geolocation r
)
select t.*,
  case when t.geolocation_zip_code_prefix is null
    or t.geolocation_lat is null
    or t.geolocation_lng is null
    or t.geolocation_city is null
    or t.geolocation_state is null then 'Missing or invalid field'
    when t.geolocation_lat not between -90 and 90 or t.geolocation_lng not between -180 and 180 then 'Value out of range'
  end validation_error
from typed t join raw_geolocation r on r.load_id = t.load_id and r.source_row = t.source_row;

create or replace view stg_orders_checked as
with typed as (
  select r.load_id, r.source_row,
    cast(case when length(trim(r.order_id)) <= 32 then trim(r.order_id) end as varchar2(32 char)) order_id,
    cast(case when length(trim(r.customer_id)) <= 32 then trim(r.customer_id) end as varchar2(32 char)) customer_id,
    cast(case when length(trim(r.order_status)) <= 150 then trim(r.order_status) end as varchar2(150 char)) order_status,
    to_date(trim(r.order_purchase_timestamp) default null on conversion error, 'FXYYYY-MM-DD HH24:MI:SS') order_purchase_timestamp,
    to_date(trim(r.order_approved_at) default null on conversion error, 'FXYYYY-MM-DD HH24:MI:SS') order_approved_at,
    to_date(trim(r.order_delivered_carrier_date) default null on conversion error, 'FXYYYY-MM-DD HH24:MI:SS') order_delivered_carrier_date,
    to_date(trim(r.order_delivered_customer_date) default null on conversion error, 'FXYYYY-MM-DD HH24:MI:SS') order_delivered_customer_date,
    to_date(trim(r.order_estimated_delivery_date) default null on conversion error, 'FXYYYY-MM-DD HH24:MI:SS') order_estimated_delivery_date
  from raw_orders r
)
select t.*,
  case when t.order_id is null
    or t.customer_id is null
    or t.order_status is null
    or t.order_purchase_timestamp is null
    or t.order_estimated_delivery_date is null
    or (t.order_approved_at is null and trim(r.order_approved_at) is not null)
    or (t.order_delivered_carrier_date is null and trim(r.order_delivered_carrier_date) is not null)
    or (t.order_delivered_customer_date is null and trim(r.order_delivered_customer_date) is not null) then 'Missing or invalid field'
    when t.order_status not in ('created','approved','processing','invoiced','shipped','delivered','unavailable','canceled') then 'Value out of range'
  end validation_error
from typed t join raw_orders r on r.load_id = t.load_id and r.source_row = t.source_row;

create or replace view stg_items_checked as
with typed as (
  select r.load_id, r.source_row,
    cast(case when length(trim(r.order_id)) <= 32 then trim(r.order_id) end as varchar2(32 char)) order_id,
    case when regexp_like(trim(r.order_item_id), '^[+-]?[0-9]+([.][0-9]+)?$') then to_number(trim(r.order_item_id) default null on conversion error, '99999999999999999999D999999999999999999', 'NLS_NUMERIC_CHARACTERS=''.,''') end order_item_id,
    cast(case when length(trim(r.product_id)) <= 32 then trim(r.product_id) end as varchar2(32 char)) product_id,
    cast(case when length(trim(r.seller_id)) <= 32 then trim(r.seller_id) end as varchar2(32 char)) seller_id,
    to_date(trim(r.shipping_limit_date) default null on conversion error, 'FXYYYY-MM-DD HH24:MI:SS') shipping_limit_date,
    case when regexp_like(trim(r.price), '^[+-]?[0-9]+([.][0-9]+)?$') then to_number(trim(r.price) default null on conversion error, '99999999999999999999D999999999999999999', 'NLS_NUMERIC_CHARACTERS=''.,''') end price,
    case when regexp_like(trim(r.freight_value), '^[+-]?[0-9]+([.][0-9]+)?$') then to_number(trim(r.freight_value) default null on conversion error, '99999999999999999999D999999999999999999', 'NLS_NUMERIC_CHARACTERS=''.,''') end freight_value
  from raw_items r
)
select t.*,
  case when t.order_id is null
    or t.order_item_id is null
    or t.product_id is null
    or t.seller_id is null
    or t.shipping_limit_date is null
    or t.price is null
    or t.freight_value is null then 'Missing or invalid field'
    when t.order_item_id < 1 or t.order_item_id != trunc(t.order_item_id) or t.price < 0 or t.freight_value < 0 then 'Value out of range'
  end validation_error
from typed t join raw_items r on r.load_id = t.load_id and r.source_row = t.source_row;

create or replace view stg_payments_checked as
with typed as (
  select r.load_id, r.source_row,
    cast(case when length(trim(r.order_id)) <= 32 then trim(r.order_id) end as varchar2(32 char)) order_id,
    case when regexp_like(trim(r.payment_sequential), '^[+-]?[0-9]+([.][0-9]+)?$') then to_number(trim(r.payment_sequential) default null on conversion error, '99999999999999999999D999999999999999999', 'NLS_NUMERIC_CHARACTERS=''.,''') end payment_sequential,
    cast(case when length(trim(r.payment_type)) <= 150 then trim(r.payment_type) end as varchar2(150 char)) payment_type,
    case when regexp_like(trim(r.payment_installments), '^[+-]?[0-9]+([.][0-9]+)?$') then to_number(trim(r.payment_installments) default null on conversion error, '99999999999999999999D999999999999999999', 'NLS_NUMERIC_CHARACTERS=''.,''') end payment_installments,
    case when regexp_like(trim(r.payment_value), '^[+-]?[0-9]+([.][0-9]+)?$') then to_number(trim(r.payment_value) default null on conversion error, '99999999999999999999D999999999999999999', 'NLS_NUMERIC_CHARACTERS=''.,''') end payment_value
  from raw_payments r
)
select t.*,
  case when t.order_id is null
    or t.payment_sequential is null
    or t.payment_type is null
    or t.payment_installments is null
    or t.payment_value is null then 'Missing or invalid field'
    when t.payment_sequential < 1 or t.payment_sequential != trunc(t.payment_sequential) or t.payment_installments < 0 or t.payment_value < 0 then 'Value out of range'
  end validation_error
from typed t join raw_payments r on r.load_id = t.load_id and r.source_row = t.source_row;

create or replace view stg_reviews_checked as
with typed as (
  select r.load_id, r.source_row,
    cast(case when length(trim(r.review_id)) <= 32 then trim(r.review_id) end as varchar2(32 char)) review_id,
    cast(case when length(trim(r.order_id)) <= 32 then trim(r.order_id) end as varchar2(32 char)) order_id,
    case when regexp_like(trim(r.review_score), '^[+-]?[0-9]+([.][0-9]+)?$') then to_number(trim(r.review_score) default null on conversion error, '99999999999999999999D999999999999999999', 'NLS_NUMERIC_CHARACTERS=''.,''') end review_score,
    cast(case when length(trim(r.review_comment_title)) <= 2000 then trim(r.review_comment_title) end as varchar2(2000 char)) review_comment_title,
    cast(case when length(trim(r.review_comment_message)) <= 2000 then trim(r.review_comment_message) end as varchar2(2000 char)) review_comment_message,
    to_date(trim(r.review_creation_date) default null on conversion error, 'FXYYYY-MM-DD HH24:MI:SS') review_creation_date,
    to_date(trim(r.review_answer_timestamp) default null on conversion error, 'FXYYYY-MM-DD HH24:MI:SS') review_answer_timestamp
  from raw_reviews r
)
select t.*,
  case when t.review_id is null
    or t.order_id is null
    or t.review_score is null
    or t.review_creation_date is null
    or t.review_answer_timestamp is null
    or (t.review_comment_title is null and trim(r.review_comment_title) is not null)
    or (t.review_comment_message is null and trim(r.review_comment_message) is not null) then 'Missing or invalid field'
    when t.review_score not between 1 and 5 or t.review_score != trunc(t.review_score) then 'Value out of range'
  end validation_error
from typed t join raw_reviews r on r.load_id = t.load_id and r.source_row = t.source_row;

create or replace package fi_validation as
  procedure stage_batch(p_load varchar2);
end;
/
create or replace package body fi_validation as
  procedure stage_batch(p_load varchar2) is
  begin
    insert into fi_rejected (load_id, dataset, source_row, reason)
      select load_id, 'categories', source_row, validation_error
      from stg_categories_checked where load_id = p_load and validation_error is not null;
    insert into stg_categories (load_id, source_row, product_category_name, product_category_name_english)
      select load_id, source_row, product_category_name, product_category_name_english from stg_categories_checked
      where load_id = p_load and validation_error is null;
    insert into fi_rejected (load_id, dataset, source_row, reason)
      select load_id, 'customers', source_row, validation_error
      from stg_customers_checked where load_id = p_load and validation_error is not null;
    insert into stg_customers (load_id, source_row, customer_id, customer_unique_id, customer_zip_code_prefix, customer_city, customer_state)
      select load_id, source_row, customer_id, customer_unique_id, customer_zip_code_prefix, customer_city, customer_state from stg_customers_checked
      where load_id = p_load and validation_error is null;
    insert into fi_rejected (load_id, dataset, source_row, reason)
      select load_id, 'sellers', source_row, validation_error
      from stg_sellers_checked where load_id = p_load and validation_error is not null;
    insert into stg_sellers (load_id, source_row, seller_id, seller_zip_code_prefix, seller_city, seller_state)
      select load_id, source_row, seller_id, seller_zip_code_prefix, seller_city, seller_state from stg_sellers_checked
      where load_id = p_load and validation_error is null;
    insert into fi_rejected (load_id, dataset, source_row, reason)
      select load_id, 'products', source_row, validation_error
      from stg_products_checked where load_id = p_load and validation_error is not null;
    insert into stg_products (load_id, source_row, product_id, product_category_name, product_name_lenght, product_description_lenght, product_photos_qty, product_weight_g, product_length_cm, product_height_cm, product_width_cm)
      select load_id, source_row, product_id, product_category_name, product_name_lenght, product_description_lenght, product_photos_qty, product_weight_g, product_length_cm, product_height_cm, product_width_cm from stg_products_checked
      where load_id = p_load and validation_error is null;
    insert into fi_rejected (load_id, dataset, source_row, reason)
      select load_id, 'geolocation', source_row, validation_error
      from stg_geolocation_checked where load_id = p_load and validation_error is not null;
    insert into stg_geolocation (load_id, source_row, geolocation_zip_code_prefix, geolocation_lat, geolocation_lng, geolocation_city, geolocation_state)
      select load_id, source_row, geolocation_zip_code_prefix, geolocation_lat, geolocation_lng, geolocation_city, geolocation_state from stg_geolocation_checked
      where load_id = p_load and validation_error is null;
    insert into fi_rejected (load_id, dataset, source_row, reason)
      select load_id, 'orders', source_row, validation_error
      from stg_orders_checked where load_id = p_load and validation_error is not null;
    insert into stg_orders (load_id, source_row, order_id, customer_id, order_status, order_purchase_timestamp, order_approved_at, order_delivered_carrier_date, order_delivered_customer_date, order_estimated_delivery_date)
      select load_id, source_row, order_id, customer_id, order_status, order_purchase_timestamp, order_approved_at, order_delivered_carrier_date, order_delivered_customer_date, order_estimated_delivery_date from stg_orders_checked
      where load_id = p_load and validation_error is null;
    insert into fi_rejected (load_id, dataset, source_row, reason)
      select load_id, 'items', source_row, validation_error
      from stg_items_checked where load_id = p_load and validation_error is not null;
    insert into stg_items (load_id, source_row, order_id, order_item_id, product_id, seller_id, shipping_limit_date, price, freight_value)
      select load_id, source_row, order_id, order_item_id, product_id, seller_id, shipping_limit_date, price, freight_value from stg_items_checked
      where load_id = p_load and validation_error is null;
    insert into fi_rejected (load_id, dataset, source_row, reason)
      select load_id, 'payments', source_row, validation_error
      from stg_payments_checked where load_id = p_load and validation_error is not null;
    insert into stg_payments (load_id, source_row, order_id, payment_sequential, payment_type, payment_installments, payment_value)
      select load_id, source_row, order_id, payment_sequential, payment_type, payment_installments, payment_value from stg_payments_checked
      where load_id = p_load and validation_error is null;
    insert into fi_rejected (load_id, dataset, source_row, reason)
      select load_id, 'reviews', source_row, validation_error
      from stg_reviews_checked where load_id = p_load and validation_error is not null;
    insert into stg_reviews (load_id, source_row, review_id, order_id, review_score, review_comment_title, review_comment_message, review_creation_date, review_answer_timestamp)
      select load_id, source_row, review_id, order_id, review_score, review_comment_title, review_comment_message, review_creation_date, review_answer_timestamp from stg_reviews_checked
      where load_id = p_load and validation_error is null;
  end;
end;
/
