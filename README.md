# FulfillIQ

FulfillIQ is a local fulfillment analytics lab for the [Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce). It uses Node.js and Express to serve Oracle reports to a React, TypeScript, and Vite dashboard.

The dashboard covers order volumes and delivery outcomes, paginated order search and drill-down, seller scorecards, product and category analytics, and the dataset-load history.

## Requirements

- Node.js **22.18 or later**, with npm. Run all npm commands from the repository root.
- **Oracle Database Free 23ai** on a disposable local instance, plus SQL*Plus or SQLcl. The API uses node-oracledb in Thin mode; Oracle Instant Client is not needed for the API.
- A browser. Docker is optional if you already have an Oracle Free instance.

## Start in fixture mode

```sh
npm ci
cp .env.example .env
```

Leave all three Oracle settings blank. In separate terminals:

```sh
npm run dev:api
npm run dev:web
```

Open [http://127.0.0.1:5173](http://127.0.0.1:5173). The API defaults to [http://127.0.0.1:3001/api/health](http://127.0.0.1:3001/api/health). The UI identifies the synthetic, read-only fixture explicitly; it is not Olist data. The fixture's API snapshot was rendered from the companion test CSVs through Oracle. Loads and SQL benchmarks require Oracle. If only some Oracle settings are supplied or a configured database is unreachable, the API fails to start instead of switching to mock mode.

## Set up the disposable Oracle schema

If you need a local instance, one option is:

```sh
docker run -d --name fulfilliq-oracle -p 127.0.0.1:1521:1521 \
  -e ORACLE_PASSWORD=LocalAdmin_123 gvenzl/oracle-free:23-slim-faststart
docker logs -f fulfilliq-oracle
```

Wait for the database readiness message before opening a SQL session. Only use these example passwords in a local disposable lab. Connect SQL*Plus or SQLcl to the Free pluggable database and enter the password when prompted:

```sh
sqlplus system@127.0.0.1:1521/FREEPDB1 @db/create-user.sql
sqlplus FULFILLIQ_LAB@127.0.0.1:1521/FREEPDB1 @db/install.sql
```

Use `LocalAdmin_123` for the example container's `SYSTEM` account and `FulfillIQ_Local_123` for the new lab account. The first script creates the lab user once. The second creates the tables, constraints, indexes, views, and packages as the lab user, reports compilation diagnostics, and exits unsuccessfully if an object is invalid. Do not connect the application as `SYSTEM`.

### Environment variables

| Setting | Default or local example | Purpose |
| --- | --- | --- |
| `PORT` | `3001` | API port; also used by the Vite development proxy |
| `HOST` | `127.0.0.1` | API listen address; keep loopback for this single-user lab |
| `ORACLE_USER` | `FULFILLIQ_LAB` | Disposable schema owner |
| `ORACLE_PASSWORD` | `FulfillIQ_Local_123` | Example local password; use the password selected at setup |
| `ORACLE_CONNECT_STRING` | `127.0.0.1:1521/FREEPDB1` | Oracle host, listener port, and service |
| `DATA_DIR` | `data/raw` | CSV directory used by the application and CLI |

Set the Oracle values in your ignored local `.env` and restart the API. Keep the lab API and the Oracle listener local; the UI is for a single operator and does not implement user accounts.

## Download and load Olist

Download the ZIP from [Kaggle](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce), then extract these files directly into [data/raw](data/raw/). The directory is ignored by Git.

| File | Contents |
| --- | --- |
| `olist_customers_dataset.csv` | Customer IDs and locations |
| `olist_geolocation_dataset.csv` | ZIP-level geographic observations |
| `olist_order_items_dataset.csv` | Products, sellers, prices, and freight per order item |
| `olist_order_payments_dataset.csv` | Payment methods, amounts, and installments |
| `olist_order_reviews_dataset.csv` | Review scores, comments, and timestamps |
| `olist_orders_dataset.csv` | Order statuses and purchase, approval, and delivery timestamps |
| `olist_products_dataset.csv` | Product categories, dimensions, and weights |
| `olist_sellers_dataset.csv` | Seller IDs and locations |
| `product_category_name_translation.csv` | Portuguese-to-English category names |

For the complete dataset, allow a few gigabytes of database space for raw, staging, indexes, and load history. Start an import with either:

```sh
npm run load
```

or **Load & performance → Run load** in the application. The CLI also accepts a directory override, for example `npm run load -- data/fixture`. An import publishes the supplied CSV set as one production snapshot; do not mix fixture and Olist files in the same directory. Raw and typed staging rows and rejection records are associated with their load ID.

To serve the built frontend and the API together:

```sh
npm run build
npm start
```

Open [http://127.0.0.1:3001](http://127.0.0.1:3001). In development, use the two commands from the fixture-mode section.

## Oracle data model

- **Raw:** `RAW_*` tables retain CSV text, source filename, source-record number, load ID, and import timestamp.
- **Staging:** `STG_*` tables expose typed columns after conversion and validation. `FI_REJECTED` records rejected source rows and reasons. Validation and deduplication are performed in `FI_VALIDATION` and `FI_DEDUP`.
- **Production:** `FI_CUSTOMERS`, `FI_SELLERS`, `FI_PRODUCTS`, `FI_ORDERS`, `FI_ITEMS`, `FI_PAYMENTS`, `FI_REVIEWS`, `FI_GEOLOCATION`, and `FI_CATEGORIES` hold domain records. `FI_DATE_DIM` and `FI_DELIVERY_FACTS` support reporting. `FI_LOAD_AUDIT` and `FI_QUERY_TIMINGS` store run history.
- **Packages:** `FI_LOADING` coordinates publication; `FI_DELIVERY_SLA` derives delivery outcomes; `FI_ORDER_METRICS`, `FI_SELLER_METRICS`, `FI_PRODUCT_METRICS`, and `FI_DASHBOARD` return reports. `FI_AUDIT` records and reads batch status, and `FI_BENCHMARK` runs the timed reports.

Money is in Brazilian reais (BRL). Dashboard revenue is recorded payment value. Seller and product revenue use item prices excluding freight; category freight share is freight divided by item price plus freight. Orders without a delivery timestamp remain pending unless they are canceled or unavailable, which are grouped as cancelled. Olist order times are displayed as recorded; load audit times are displayed in UTC.

## API

| Method and path | Use |
| --- | --- |
| `GET /api/health` | API mode and readiness |
| `GET /api/dashboard/summary` | Operations KPIs and seller rankings |
| `GET /api/orders` | Filters: `orderId`, `customerId`, `sellerId`, `status`, `deliveryStatus`, `from`, `to`; purchase dates are inclusive and use `YYYY-MM-DD` |
| `GET /api/orders/:orderId` | Timeline, customer, sellers, items, payments, and reviews |
| `GET /api/sellers/performance` | Seller scorecards ordered by item revenue |
| `GET /api/products/categories` | Category sales, monthly item revenue, freight share, and top products |
| `GET /api/performance/last-load` | Latest batch, last successful batch, and query timings |
| `POST /api/load/run` | Start import from the configured directory; send `Content-Type: application/json` and `{}`; returns `202` and the batch ID |
| `GET /api/load/status/:loadId` | Poll a particular batch by ID |

Order and seller lists use `page` (default 1) and `pageSize` (default 25, maximum 100). Delivery filters are `on_time`, `delayed`, `pending`, and `cancelled`. Order status uses Olist values such as `delivered`, `shipped`, and `canceled`.

## Tests and benchmarks

```sh
npm test
npm run build
```

The API tests run without Oracle. To run the SQL smoke checks against the real Oracle packages, load the small fixture into your disposable schema first. This replaces the current reporting snapshot:

```sh
npm run load -- data/fixture
sqlplus FULFILLIQ_LAB@127.0.0.1:1521/FREEPDB1 @db/verify-fixture.sql
```

To run benchmarks, publish a fixture or Olist batch and use either command:

```sh
npm run benchmark
sqlplus FULFILLIQ_LAB@127.0.0.1:1521/FREEPDB1 @db/benchmark.sql
```

Both commands run four database reports and save their durations. Refresh **Load & performance** to see timings for the last successful batch.

## Reset the disposable lab

**Destructive to the lab only.** Stop the API and any loaders or benchmarks first. This deletes lab rows, snapshots, and audit history and reinstalls the objects; it does not delete the user or source CSVs. It refuses to run if the login or current schema is not `FULFILLIQ_LAB`.

```sh
sqlplus FULFILLIQ_LAB@127.0.0.1:1521/FREEPDB1 @db/reset.sql
```

Load the fixture or Olist data again after resetting.
