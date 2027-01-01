import express from 'express';
import type { ErrorRequestHandler, Request } from 'express';
import type { OrderFilters, Paging, Repository } from './contracts.ts';
import { deliveryStatuses, orderStatuses } from './contracts.ts';
import { LoadConflict } from './load.ts';

class InputError extends Error {}

function value(req: Request, key: string) {
  const entry = req.query[key];
  if (entry === undefined || entry === '') return null;
  if (typeof entry !== 'string') throw new InputError(key + ' must be supplied once.');
  return entry;
}

function integer(req: Request, key: string, fallback: number, maximum: number) {
  const entry = value(req, key);
  if (entry === null) return fallback;
  const number = Number(entry);
  if (!/^\d+$/.test(entry) || !Number.isSafeInteger(number) || number < 1 || number > maximum) {
    throw new InputError(key + ' must be an integer between 1 and ' + maximum + '.');
  }
  return number;
}

function paging(req: Request): Paging {
  return { page: integer(req, 'page', 1, 1000000), pageSize: integer(req, 'pageSize', 25, 100) };
}

function id(entry: string | null, label: string) {
  if (entry && !/^[a-fA-F0-9]{32}$/.test(entry)) throw new InputError(label + ' must be a 32-character hexadecimal ID.');
  return entry?.toLowerCase() ?? null;
}

function enumValue<T extends string>(req: Request, key: string, allowed: readonly T[]) {
  const entry = value(req, key);
  if (entry !== null && !allowed.includes(entry as T)) throw new InputError('Unknown ' + key + '.');
  return entry as T | null;
}

function purchaseDate(req: Request, key: string) {
  const day = value(req, key);
  if (!day) return null;
  const parsed = new Date(day + 'T00:00:00Z');
  if (!/^[1-9][0-9]{3}-[0-9]{2}-[0-9]{2}$/.test(day) || !Number.isFinite(+parsed) ||
      parsed.toISOString().slice(0, 10) !== day) {
    throw new InputError(key + ' must be a valid YYYY-MM-DD date.');
  }
  return day;
}

function filters(req: Request): OrderFilters {
  const from = purchaseDate(req, 'from');
  const to = purchaseDate(req, 'to');
  if (from && to && from > to) throw new InputError('from cannot be later than to.');
  return {
    ...paging(req), from, to,
    orderId: id(value(req, 'orderId'), 'orderId'),
    customerId: id(value(req, 'customerId'), 'customerId'),
    sellerId: id(value(req, 'sellerId'), 'sellerId'),
    status: enumValue(req, 'status', orderStatuses),
    deliveryStatus: enumValue(req, 'deliveryStatus', deliveryStatuses),
  };
}

export function createApp(repository: Repository, runLoad?: () => Promise<string>) {
  const app = express();
  app.disable('x-powered-by');
  app.use('/api', (_req, res, next) => {
    res.set('Cache-Control', 'no-store');
    res.set('X-Content-Type-Options', 'nosniff');
    next();
  });

  app.get('/api/health', (_req, res) => { res.json({ status: 'ok', mode: repository.mode }); });
  app.get('/api/dashboard/summary', async (_req, res) => { res.json(await repository.summary()); });
  app.get('/api/orders', async (req, res) => { res.json(await repository.orders(filters(req))); });
  app.get('/api/orders/:orderId', async (req, res) => {
    const order = await repository.detail(id(req.params.orderId, 'orderId')!);
    if (!order) res.status(404).json({ error: 'Order not found.' });
    else res.json(order);
  });
  app.get('/api/sellers/performance', async (req, res) => { res.json(await repository.sellers(paging(req))); });
  app.get('/api/products/categories', async (_req, res) => { res.json(await repository.categories()); });
  app.get('/api/performance/last-load', async (_req, res) => { res.json(await repository.performance()); });
  app.post('/api/load/run', async (req, res) => {
    if (!['localhost', '127.0.0.1', '[::1]'].includes(req.hostname) ||
        req.get('Sec-Fetch-Site') === 'cross-site') {
      res.status(403).json({ error: 'Loads must be started from the local lab.' });
    } else if (!req.is('application/json')) {
      res.status(415).json({ error: 'Use application/json to start a load.' });
    } else if (!runLoad) {
      res.status(503).json({ error: 'Configure the disposable Oracle schema to run a load.' });
    } else {
      const loadId = await runLoad();
      res.location('/api/load/status/' + loadId).status(202).json({ loadId, status: 'running' });
    }
  });
  app.get('/api/load/status/:loadId', async (req, res) => {
    const { loadId } = req.params;
    if (!/^[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}$/i.test(loadId)) throw new InputError('Invalid load ID.');
    const batch = await repository.loadStatus(loadId.toLowerCase());
    if (!batch) res.status(404).json({ error: 'Batch not found.' });
    else res.json(batch);
  });

  app.use('/api', (_req, res) => { res.status(404).json({ error: 'Unknown API endpoint.' }); });
  const handleError: ErrorRequestHandler = (error, _req, res, next) => {
    if (res.headersSent) return next(error);
    if (error instanceof InputError) res.status(400).json({ error: error.message });
    else if (error instanceof LoadConflict) res.status(409).json({ error: error.message });
    else if (error instanceof URIError) res.status(400).json({ error: 'Invalid URL.' });
    else {
      console.error('FulfillIQ request failed:', (error as { code?: string }).code ?? 'unexpected error');
      res.status(500).json({ error: 'The request could not be completed.' });
    }
  };
  app.use(handleError);
  return app;
}
