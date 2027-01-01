import oracledb from 'oracledb';
import type { BindParameters, Connection, Pool, PoolAttributes } from 'oracledb';
import type { Categories, Dashboard, LoadStatus, OrderDetail, OrderFilters, OrderPage, Paging, Performance, Repository, SellerPage } from './contracts.ts';

export function oracleConfig(env: NodeJS.ProcessEnv): PoolAttributes | null {
  const { ORACLE_USER: user, ORACLE_PASSWORD: password, ORACLE_CONNECT_STRING: connectString } = env;
  if (!user && !password && !connectString) return null;
  if (!user || !password || !connectString) {
    throw new Error('Set ORACLE_USER, ORACLE_PASSWORD, and ORACLE_CONNECT_STRING together.');
  }
  return { user, password, connectString, poolMin: 1, poolMax: 5, poolIncrement: 1 };
}

export async function withConnection<T>(pool: Pool, work: (connection: Connection) => Promise<T>): Promise<T> {
  const connection = await pool.getConnection();
  try {
    return await work(connection);
  } finally {
    await connection.close();
  }
}

export async function createPool(config: PoolAttributes): Promise<Pool> {
  const pool = await oracledb.createPool(config);
  try {
    await withConnection(pool, connection => connection.execute('select 1 from dual'));
    return pool;
  } catch (error) {
    await pool.close();
    throw error;
  }
}

export function oracleRepository(pool: Pool): Repository {
  function query<T>(expression: string, binds: BindParameters = {}): Promise<T> {
    return withConnection(pool, async connection => {
      const result = await connection.execute<[string | null]>(
        'select ' + expression + ' as payload from dual', binds,
        { fetchTypeHandler: metadata => metadata.dbType === oracledb.DB_TYPE_CLOB ? { type: oracledb.STRING } : undefined },
      );
      const payload = result.rows?.[0]?.[0];
      return payload == null ? null as T : JSON.parse(payload) as T;
    });
  }

  return {
    mode: 'oracle',
    summary: () => query<Dashboard>('fi_dashboard.summary()'),
    orders: ({ orderId, customerId, sellerId, status, from, to, deliveryStatus, page, pageSize }: OrderFilters) => query<OrderPage>(
      'fi_order_metrics.search_orders(:orderId, :customerId, :sellerId, :status, :purchaseFrom, :purchaseTo, :deliveryStatus, :page, :pageSize)',
      { orderId, customerId, sellerId, status, purchaseFrom: from, purchaseTo: to, deliveryStatus, page, pageSize },
    ),
    detail: orderId => query<OrderDetail | null>('fi_order_metrics.order_detail(:orderId)', { orderId }),
    sellers: (paging: Paging) => query<SellerPage>('fi_seller_metrics.performance(:page, :pageSize)', { ...paging }),
    categories: () => query<Categories>('fi_product_metrics.categories()'),
    performance: () => query<Performance>('fi_audit.last_load()'),
    loadStatus: loadId => query<LoadStatus | null>('fi_audit.batch_status(:loadId)', { loadId }),
  };
}
