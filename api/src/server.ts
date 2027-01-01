import './env.ts';
import { existsSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import express from 'express';
import { createApp } from './app.ts';
import { startLoad } from './load.ts';
import { mockRepository } from './mock.ts';
import { createPool, oracleConfig, oracleRepository } from './oracle.ts';

const config = oracleConfig(process.env);
const pool = config ? await createPool(config) : null;
const repository = pool ? oracleRepository(pool) : mockRepository();
let activeLoad: Promise<unknown> | undefined;
const app = createApp(repository, pool ? async () => {
  const { loadId, completion } = await startLoad(pool, process.env.DATA_DIR ?? 'data/raw');
  activeLoad = completion.catch(error => console.error('Could not finalize load:', error.code ?? 'unexpected error'));
  return loadId;
} : undefined);

const site = fileURLToPath(new URL('../../web/dist/', import.meta.url));
if (existsSync(site)) {
  app.use(express.static(site));
  app.get('/{*path}', (_req, res) => { res.sendFile('index.html', { root: site }); });
}

const host = process.env.HOST ?? '127.0.0.1';
const port = Number(process.env.PORT ?? 3001);
const server = app.listen(port, host, () => console.log('FulfillIQ API: http://%s:%d (%s)', host, port, repository.mode));
server.on('error', async error => {
  console.error(error.message);
  await pool?.close();
  process.exitCode = 1;
});
for (const signal of ['SIGINT', 'SIGTERM'] as const) {
  process.once(signal, () => {
    server.close(async () => {
      await activeLoad;
      await pool?.close();
    });
  });
}
