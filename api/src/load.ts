import { randomUUID } from 'node:crypto';
import { createReadStream } from 'node:fs';
import { resolve } from 'node:path';
import { pipeline } from 'node:stream/promises';
import { parse } from 'csv-parse';
import oracledb from 'oracledb';
import type { Connection, Pool } from 'oracledb';
import { datasets } from './datasets.ts';

export class LoadConflict extends Error {}

export async function startLoad(pool: Pool, dataDir: string) {
  const loadId = randomUUID();
  const connection = await pool.getConnection();
  try {
    await connection.execute(
      `begin
        if sys_context('USERENV', 'SESSION_USER') <> 'FULFILLIQ_LAB'
          or sys_context('USERENV', 'CURRENT_SCHEMA') <> 'FULFILLIQ_LAB' then
          raise_application_error(-20000, 'Loading is restricted to FULFILLIQ_LAB');
        end if;
        fi_audit.start_batch(:loadId);
      end;`,
      { loadId },
    );
  } catch (error) {
    await connection.close();
    if ((error as { errorNum?: number }).errorNum === 1) throw new LoadConflict('A load is already running.');
    throw error;
  }

  const completion = processBatch(connection, dataDir, loadId).finally(() => connection.close());
  return { loadId, completion };
}

async function processBatch(connection: Connection, dataDir: string, loadId: string) {
  let processed = 0;
  let step = 'Preparing batch';
  try {
    for (const [table, [filename, ...fields]] of Object.entries(datasets)) {
      step = filename;
      let recordNumber = 1;
      let batch: (string | number | null)[][] = [];
      const columns = ['load_id', 'source_file', 'source_row', ...fields];
      const statement = `insert into raw_${table} (${columns.join(', ')})
        values (${columns.map((_, index) => ':' + (index + 1)).join(', ')})`;
      const bindDefs = [
        { type: oracledb.STRING, maxSize: 36 },
        { type: oracledb.STRING, maxSize: 128 },
        { type: oracledb.NUMBER },
        ...fields.map(field => ({ type: oracledb.STRING, maxSize: field.startsWith('review_comment_') ? 8000 : 1024 })),
      ];

      async function writeBatch() {
        if (!batch.length) return;
        const result = await connection.executeMany(statement, batch, { bindDefs, batchErrors: true });
        for (const error of result.batchErrors ?? []) {
          const sourceRow = error.offset == null ? undefined : batch[error.offset]?.[2];
          if (typeof sourceRow !== 'number') throw error;
          await connection.execute(
            'insert into fi_rejected (load_id, dataset, source_row, reason) values (:loadId, :dataset, :sourceRow, :reason)',
            { loadId, dataset: table, sourceRow, reason: 'Value exceeds raw column limits' },
          );
        }
        processed += batch.length;
        await connection.execute('begin fi_audit.progress(:loadId, :processed); end;', { loadId, processed });
        await connection.commit();
        batch = [];
      }

      let headerRead = false;
      const parser = parse({
        bom: true, skip_empty_lines: true, max_record_size: 128 * 1024,
        columns(headers: string[]) {
          if (headers.length !== fields.length || !fields.every(field => headers.includes(field))) {
            throw new Error('CSV header does not match the expected columns.');
          }
          headerRead = true;
          return headers;
        },
      });

      await pipeline(createReadStream(resolve(dataDir, filename)), parser, async source => {
        for await (const record of source as AsyncIterable<Record<string, string>>) {
          recordNumber += 1;
          const values = fields.map(field => record[field] === '' ? null : record[field]);
          const exceedsLimit = fields.some((field, index) =>
            [...(values[index] ?? '')].length > (field.startsWith('review_comment_') ? 2000 : 256));
          if (exceedsLimit) {
            await writeBatch();
            await connection.execute(
              'insert into fi_rejected (load_id, dataset, source_row, reason) values (:loadId, :dataset, :sourceRow, :reason)',
              { loadId, dataset: table, sourceRow: recordNumber, reason: 'Value exceeds raw column limits' },
            );
            processed += 1;
            await connection.execute('begin fi_audit.progress(:loadId, :processed); end;', { loadId, processed });
            await connection.commit();
          } else {
            batch.push([loadId, filename, recordNumber, ...values]);
            if (batch.length >= 1000) await writeBatch();
          }
        }
        await writeBatch();
      });
      if (!headerRead) throw new Error('The CSV file has no header.');
    }

    step = 'Publishing dataset';
    await connection.execute('begin fi_loading.publish_batch(:loadId); end;', { loadId });
    await connection.commit();
    return true;
  } catch (error) {
    await connection.rollback();
    const cause = error as { code?: string; errorNum?: number; message?: string };
    const reason = cause.code === 'ENOENT' ? 'CSV file not found'
      : cause.errorNum === 20003 ? 'No valid orders to publish'
      : cause.code?.startsWith('CSV_') ? 'Malformed CSV'
      : cause.message === 'CSV header does not match the expected columns.' || cause.message === 'The CSV file has no header.'
        ? cause.message : 'Load could not be completed';
    await connection.execute('begin fi_audit.finish_batch(:loadId, :status, :message); end;',
      { loadId, status: 'failed', message: step + ': ' + reason });
    await connection.commit();
    console.error('FulfillIQ load %s failed at %s (%s)', loadId, step, cause.code ?? 'validation');
    return false;
  }
}
