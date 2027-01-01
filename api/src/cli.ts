import './env.ts';
import { createPool, oracleConfig, oracleRepository, withConnection } from './oracle.ts';
import { startLoad } from './load.ts';

async function main() {
  const command = process.argv[2];
  if (command !== 'load' && command !== 'benchmark') throw new Error('Expected load or benchmark.');
  const config = oracleConfig(process.env);
  if (!config) throw new Error('Configure Oracle before running this command.');
  const pool = await createPool(config);
  try {
    const repository = oracleRepository(pool);
    if (command === 'load') {
      const { loadId, completion } = await startLoad(pool, process.argv[3] ?? process.env.DATA_DIR ?? 'data/raw');
      console.log('Load started:', loadId);
      const succeeded = await completion;
      console.log(JSON.stringify(await repository.loadStatus(loadId), null, 2));
      if (!succeeded) process.exitCode = 1;
    } else {
      await withConnection(pool, connection => connection.execute('begin fi_benchmark.run; end;', [], { autoCommit: true }));
      console.table((await repository.performance()).queryTimings);
    }
  } finally {
    await pool.close();
  }
}

main().catch(error => {
  console.error(error.message);
  process.exitCode = 1;
});
