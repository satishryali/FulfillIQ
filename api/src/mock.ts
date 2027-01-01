import { readFileSync } from 'node:fs';
import type { Categories, Dashboard, OrderDetail, OrderRow, Repository, Seller } from './contracts.ts';

interface Snapshot {
  summary: Dashboard;
  orders: OrderRow[];
  details: OrderDetail[];
  sellers: Seller[];
  categories: Categories;
}

export function mockRepository(): Repository {
  const snapshot = JSON.parse(readFileSync(new URL('../../data/fixture/mock-snapshot.json', import.meta.url), 'utf8')) as Snapshot;
  const details = new Map(snapshot.details.map(order => [order.orderId, order]));

  return {
    mode: 'mock',
    summary: async () => snapshot.summary,
    orders: async ({ orderId, customerId, sellerId, status, deliveryStatus, from, to, page, pageSize }) => {
      const filtered = snapshot.orders.filter(order => {
        const day = order.purchasedAt.slice(0, 10);
        return (!orderId || order.orderId === orderId) &&
          (!customerId || order.customerId === customerId) &&
          (!sellerId || details.get(order.orderId)?.sellers.some(seller => seller.id === sellerId)) &&
          (!status || order.status === status) &&
          (!deliveryStatus || order.deliveryStatus === deliveryStatus) &&
          (!from || day >= from) && (!to || day <= to);
      });
      return { page, pageSize, total: filtered.length, orders: filtered.slice((page - 1) * pageSize, page * pageSize) };
    },
    detail: async orderId => details.get(orderId) ?? null,
    sellers: async ({ page, pageSize }) => ({
      page, pageSize, total: snapshot.sellers.length,
      sellers: snapshot.sellers.slice((page - 1) * pageSize, page * pageSize),
    }),
    categories: async () => snapshot.categories,
    performance: async () => ({ lastLoad: null, lastSuccessfulBatch: null, queryTimings: [] }),
    loadStatus: async () => null,
  };
}
