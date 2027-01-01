import assert from 'node:assert/strict';
import { once } from 'node:events';
import { after, before, test } from 'node:test';
import { createApp } from './app.ts';
import { mockRepository } from './mock.ts';
import { oracleConfig } from './oracle.ts';

const server = createApp(mockRepository()).listen(0, '127.0.0.1');
let base: string;

before(async () => {
  await once(server, 'listening');
  const address = server.address();
  assert(address && typeof address !== 'string');
  base = 'http://127.0.0.1:' + address.port + '/api';
});
after(() => { server.close(); });

async function json(path: string) {
  const response = await fetch(base + path);
  assert.equal(response.status, 200);
  return response.json();
}

test('mock health and dashboard reflect the small fixture', async () => {
  assert.deepEqual(await json('/health'), { status: 'ok', mode: 'mock' });
  const summary = await json('/dashboard/summary');
  assert.equal(summary.totalOrders, 4);
  assert.equal(summary.totalRevenue, 367);
  assert.equal(summary.delayedOrders, 1);
  assert.equal(summary.cancelledOrders, 1);
  assert.equal(summary.averageReviewScore, 3.5);
});

test('order filters, pagination and details return bounded results', async () => {
  const first = await json('/orders?status=delivered&from=2018-04-01&to=2018-04-02&pageSize=1');
  const second = await json('/orders?status=delivered&page=2&pageSize=1');
  assert.equal(first.total, 2);
  assert.equal(first.orders.length, 1);
  assert.notEqual(first.orders[0].orderId, second.orders[0].orderId);
  const detail = await json('/orders/' + second.orders[0].orderId);
  assert.equal(detail.items.length, 2);
  assert.equal(detail.payments.length, 2);
  assert.equal(detail.reviews.length, 1);
  const bySeller = await json('/orders?sellerId=' + detail.sellers[0].id);
  assert.equal(bySeller.total, 2);
});

test('analytics and mock audit endpoints return the expected shapes', async () => {
  assert.equal((await json('/sellers/performance?pageSize=1')).sellers.length, 1);
  assert.equal((await json('/products/categories')).categories.length, 2);
  assert.deepEqual(await json('/performance/last-load'), { lastLoad: null, lastSuccessfulBatch: null, queryTimings: [] });
});

test('rejects invalid query parameters and does not mutate in mock mode', async () => {
  assert.equal((await fetch(base + '/orders?page=0')).status, 400);
  assert.equal((await fetch(base + '/orders?from=2018-02-30')).status, 400);
  assert.equal((await fetch(base + '/orders?page=1&page=2')).status, 400);
  assert.equal((await fetch(base + '/orders?orderId=' + encodeURIComponent("O'list"))).status, 400);
  assert.equal((await fetch(base + '/orders/' + '0'.repeat(32))).status, 404);
  assert.equal((await fetch(base + '/load/status/unknown')).status, 400);
  assert.equal((await fetch(base + '/load/run', {
    method: 'POST', headers: { 'Content-Type': 'application/json' }, body: '{}',
  })).status, 503);
  assert.equal((await fetch(base + '/load/run', {
    method: 'POST', headers: { 'Content-Type': 'application/json', 'Sec-Fetch-Site': 'cross-site' }, body: '{}',
  })).status, 403);
  assert.throws(() => oracleConfig({ ORACLE_USER: 'FULFILLIQ_LAB' }), /together/);
});
