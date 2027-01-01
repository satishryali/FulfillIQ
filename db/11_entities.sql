create table raw_categories (
  load_id varchar2(36) not null references fi_load_audit(load_id),
  source_file varchar2(128) not null,
  source_row number not null,
  loaded_at timestamp default systimestamp not null,
  product_category_name varchar2(256 char),
  product_category_name_english varchar2(256 char),
  constraint raw_categories_pk primary key (load_id, source_row)
);

create table stg_categories (
  load_id varchar2(36) not null,
  source_row number not null,
  product_category_name varchar2(150 char),
  product_category_name_english varchar2(150 char),
  constraint stg_categories_pk primary key (load_id, source_row)
);

create table fi_categories (
  product_category_name varchar2(150 char) not null,
  product_category_name_english varchar2(150 char) not null,
  constraint fi_categories_pk primary key (product_category_name)
);

create table raw_customers (
  load_id varchar2(36) not null references fi_load_audit(load_id),
  source_file varchar2(128) not null,
  source_row number not null,
  loaded_at timestamp default systimestamp not null,
  customer_id varchar2(256 char),
  customer_unique_id varchar2(256 char),
  customer_zip_code_prefix varchar2(256 char),
  customer_city varchar2(256 char),
  customer_state varchar2(256 char),
  constraint raw_customers_pk primary key (load_id, source_row)
);

create table stg_customers (
  load_id varchar2(36) not null,
  source_row number not null,
  customer_id varchar2(32 char),
  customer_unique_id varchar2(32 char),
  customer_zip_code_prefix varchar2(5 char),
  customer_city varchar2(150 char),
  customer_state varchar2(2 char),
  constraint stg_customers_pk primary key (load_id, source_row)
);

create table fi_customers (
  customer_id varchar2(32 char) not null,
  customer_unique_id varchar2(32 char) not null,
  customer_zip_code_prefix varchar2(5 char) not null,
  customer_city varchar2(150 char) not null,
  customer_state varchar2(2 char) not null,
  constraint fi_customers_pk primary key (customer_id)
);

create table raw_sellers (
  load_id varchar2(36) not null references fi_load_audit(load_id),
  source_file varchar2(128) not null,
  source_row number not null,
  loaded_at timestamp default systimestamp not null,
  seller_id varchar2(256 char),
  seller_zip_code_prefix varchar2(256 char),
  seller_city varchar2(256 char),
  seller_state varchar2(256 char),
  constraint raw_sellers_pk primary key (load_id, source_row)
);

create table stg_sellers (
  load_id varchar2(36) not null,
  source_row number not null,
  seller_id varchar2(32 char),
  seller_zip_code_prefix varchar2(5 char),
  seller_city varchar2(150 char),
  seller_state varchar2(2 char),
  constraint stg_sellers_pk primary key (load_id, source_row)
);

create table fi_sellers (
  seller_id varchar2(32 char) not null,
  seller_zip_code_prefix varchar2(5 char) not null,
  seller_city varchar2(150 char) not null,
  seller_state varchar2(2 char) not null,
  constraint fi_sellers_pk primary key (seller_id)
);

create table raw_products (
  load_id varchar2(36) not null references fi_load_audit(load_id),
  source_file varchar2(128) not null,
  source_row number not null,
  loaded_at timestamp default systimestamp not null,
  product_id varchar2(256 char),
  product_category_name varchar2(256 char),
  product_name_lenght varchar2(256 char),
  product_description_lenght varchar2(256 char),
  product_photos_qty varchar2(256 char),
  product_weight_g varchar2(256 char),
  product_length_cm varchar2(256 char),
  product_height_cm varchar2(256 char),
  product_width_cm varchar2(256 char),
  constraint raw_products_pk primary key (load_id, source_row)
);

create table stg_products (
  load_id varchar2(36) not null,
  source_row number not null,
  product_id varchar2(32 char),
  product_category_name varchar2(150 char),
  product_name_lenght number,
  product_description_lenght number,
  product_photos_qty number,
  product_weight_g number,
  product_length_cm number,
  product_height_cm number,
  product_width_cm number,
  constraint stg_products_pk primary key (load_id, source_row)
);

create table fi_products (
  product_id varchar2(32 char) not null,
  product_category_name varchar2(150 char),
  product_name_lenght number,
  product_description_lenght number,
  product_photos_qty number,
  product_weight_g number,
  product_length_cm number,
  product_height_cm number,
  product_width_cm number,
  constraint fi_products_pk primary key (product_id)
);

create table raw_geolocation (
  load_id varchar2(36) not null references fi_load_audit(load_id),
  source_file varchar2(128) not null,
  source_row number not null,
  loaded_at timestamp default systimestamp not null,
  geolocation_zip_code_prefix varchar2(256 char),
  geolocation_lat varchar2(256 char),
  geolocation_lng varchar2(256 char),
  geolocation_city varchar2(256 char),
  geolocation_state varchar2(256 char),
  constraint raw_geolocation_pk primary key (load_id, source_row)
);

create table stg_geolocation (
  load_id varchar2(36) not null,
  source_row number not null,
  geolocation_zip_code_prefix varchar2(5 char),
  geolocation_lat number,
  geolocation_lng number,
  geolocation_city varchar2(150 char),
  geolocation_state varchar2(2 char),
  constraint stg_geolocation_pk primary key (load_id, source_row)
);

create table fi_geolocation (
  geolocation_zip_code_prefix varchar2(5 char) not null,
  geolocation_lat number not null,
  geolocation_lng number not null,
  geolocation_city varchar2(150 char) not null,
  geolocation_state varchar2(2 char) not null,
  constraint fi_geolocation_pk primary key (geolocation_zip_code_prefix, geolocation_lat, geolocation_lng, geolocation_city, geolocation_state),
  constraint fi_geolocation_ck check (not (geolocation_lat not between -90 and 90 or geolocation_lng not between -180 and 180))
);

create table raw_orders (
  load_id varchar2(36) not null references fi_load_audit(load_id),
  source_file varchar2(128) not null,
  source_row number not null,
  loaded_at timestamp default systimestamp not null,
  order_id varchar2(256 char),
  customer_id varchar2(256 char),
  order_status varchar2(256 char),
  order_purchase_timestamp varchar2(256 char),
  order_approved_at varchar2(256 char),
  order_delivered_carrier_date varchar2(256 char),
  order_delivered_customer_date varchar2(256 char),
  order_estimated_delivery_date varchar2(256 char),
  constraint raw_orders_pk primary key (load_id, source_row)
);

create table stg_orders (
  load_id varchar2(36) not null,
  source_row number not null,
  order_id varchar2(32 char),
  customer_id varchar2(32 char),
  order_status varchar2(150 char),
  order_purchase_timestamp date,
  order_approved_at date,
  order_delivered_carrier_date date,
  order_delivered_customer_date date,
  order_estimated_delivery_date date,
  constraint stg_orders_pk primary key (load_id, source_row)
);

create table fi_orders (
  order_id varchar2(32 char) not null,
  customer_id varchar2(32 char) not null,
  order_status varchar2(150 char) not null,
  order_purchase_timestamp date not null,
  order_approved_at date,
  order_delivered_carrier_date date,
  order_delivered_customer_date date,
  order_estimated_delivery_date date not null,
  constraint fi_orders_pk primary key (order_id),
  foreign key (customer_id) references fi_customers(customer_id),
  constraint fi_orders_ck check (not (order_status not in ('created','approved','processing','invoiced','shipped','delivered','unavailable','canceled')))
);

create table raw_items (
  load_id varchar2(36) not null references fi_load_audit(load_id),
  source_file varchar2(128) not null,
  source_row number not null,
  loaded_at timestamp default systimestamp not null,
  order_id varchar2(256 char),
  order_item_id varchar2(256 char),
  product_id varchar2(256 char),
  seller_id varchar2(256 char),
  shipping_limit_date varchar2(256 char),
  price varchar2(256 char),
  freight_value varchar2(256 char),
  constraint raw_items_pk primary key (load_id, source_row)
);

create table stg_items (
  load_id varchar2(36) not null,
  source_row number not null,
  order_id varchar2(32 char),
  order_item_id number,
  product_id varchar2(32 char),
  seller_id varchar2(32 char),
  shipping_limit_date date,
  price number,
  freight_value number,
  constraint stg_items_pk primary key (load_id, source_row)
);

create table fi_items (
  order_id varchar2(32 char) not null,
  order_item_id number not null,
  product_id varchar2(32 char) not null,
  seller_id varchar2(32 char) not null,
  shipping_limit_date date not null,
  price number not null,
  freight_value number not null,
  constraint fi_items_pk primary key (order_id, order_item_id),
  foreign key (order_id) references fi_orders(order_id),
  foreign key (seller_id) references fi_sellers(seller_id),
  foreign key (product_id) references fi_products(product_id),
  constraint fi_items_ck check (not (order_item_id < 1 or order_item_id != trunc(order_item_id) or price < 0 or freight_value < 0))
);

create table raw_payments (
  load_id varchar2(36) not null references fi_load_audit(load_id),
  source_file varchar2(128) not null,
  source_row number not null,
  loaded_at timestamp default systimestamp not null,
  order_id varchar2(256 char),
  payment_sequential varchar2(256 char),
  payment_type varchar2(256 char),
  payment_installments varchar2(256 char),
  payment_value varchar2(256 char),
  constraint raw_payments_pk primary key (load_id, source_row)
);

create table stg_payments (
  load_id varchar2(36) not null,
  source_row number not null,
  order_id varchar2(32 char),
  payment_sequential number,
  payment_type varchar2(150 char),
  payment_installments number,
  payment_value number,
  constraint stg_payments_pk primary key (load_id, source_row)
);

create table fi_payments (
  order_id varchar2(32 char) not null,
  payment_sequential number not null,
  payment_type varchar2(150 char) not null,
  payment_installments number not null,
  payment_value number not null,
  constraint fi_payments_pk primary key (order_id, payment_sequential),
  foreign key (order_id) references fi_orders(order_id),
  constraint fi_payments_ck check (not (payment_sequential < 1 or payment_sequential != trunc(payment_sequential) or payment_installments < 0 or payment_value < 0))
);

create table raw_reviews (
  load_id varchar2(36) not null references fi_load_audit(load_id),
  source_file varchar2(128) not null,
  source_row number not null,
  loaded_at timestamp default systimestamp not null,
  review_id varchar2(256 char),
  order_id varchar2(256 char),
  review_score varchar2(256 char),
  review_comment_title varchar2(2000 char),
  review_comment_message varchar2(2000 char),
  review_creation_date varchar2(256 char),
  review_answer_timestamp varchar2(256 char),
  constraint raw_reviews_pk primary key (load_id, source_row)
);

create table stg_reviews (
  load_id varchar2(36) not null,
  source_row number not null,
  review_id varchar2(32 char),
  order_id varchar2(32 char),
  review_score number,
  review_comment_title varchar2(2000 char),
  review_comment_message varchar2(2000 char),
  review_creation_date date,
  review_answer_timestamp date,
  constraint stg_reviews_pk primary key (load_id, source_row)
);

create table fi_reviews (
  review_id varchar2(32 char) not null,
  order_id varchar2(32 char) not null,
  review_score number not null,
  review_comment_title varchar2(2000 char),
  review_comment_message varchar2(2000 char),
  review_creation_date date not null,
  review_answer_timestamp date not null,
  constraint fi_reviews_pk primary key (order_id, review_id),
  foreign key (order_id) references fi_orders(order_id),
  constraint fi_reviews_ck check (not (review_score not between 1 and 5 or review_score != trunc(review_score)))
);
