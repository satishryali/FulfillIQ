import { Play, RefreshCw } from 'lucide-react';
import { useEffect, useState } from 'react';
import type { LoadStatus, Performance as Metrics } from '../../api/src/contracts.ts';
import { date, number, request, useApi } from './api.ts';
import { Badge, PageHeader, Panel, State, Table } from './ui.tsx';

export function Performance({ mode }: { mode?: 'mock' | 'oracle' }) {
  const [refresh, setRefresh] = useState(0);
  const [loadId, setLoadId] = useState<string>();
  const [live, setLive] = useState<LoadStatus>();
  const [submitting, setSubmitting] = useState(false);
  const [runError, setRunError] = useState<string>();
  const { data, error } = useApi<Metrics>('/performance/last-load', refresh);
  const activeId = loadId ?? (data?.lastLoad?.status === 'running' ? data.lastLoad.loadId : undefined);

  useEffect(() => {
    if (!activeId) return;
    const controller = new AbortController();
    let timer: number;
    async function check() {
      try {
        const status = await request<LoadStatus>('/load/status/' + activeId, { signal: controller.signal });
        if (controller.signal.aborted) return;
        setLive(status);
        if (status.status === 'running') timer = window.setTimeout(check, 1500);
        else {
          setLoadId(undefined);
          setRefresh(value => value + 1);
        }
      } catch (error) {
        if (controller.signal.aborted) return;
        setRunError((error as Error).message);
        timer = window.setTimeout(check, 4000);
      }
    }
    void check();
    return () => { controller.abort(); window.clearTimeout(timer); };
  }, [activeId]);

  async function run() {
    setSubmitting(true);
    setRunError(undefined);
    setLive(undefined);
    try {
      const started = await request<{ loadId: string }>('/load/run', {
        method: 'POST', headers: { 'Content-Type': 'application/json' }, body: '{}',
      });
      setLoadId(started.loadId);
    } catch (error) { setRunError((error as Error).message); }
    finally { setSubmitting(false); }
  }

  const batch = (activeId && live?.loadId === activeId ? live : data?.lastLoad) ?? live;
  return <>
    <PageHeader title="Load & performance" description="Inspect CSV imports and execution timings from the Oracle lab." action={<div className="status-pair">
      <button className="button" type="button" onClick={() => setRefresh(value => value + 1)}><RefreshCw size={16} />Refresh</button>
      <button className="button primary" type="button" disabled={mode !== 'oracle' || submitting || !!activeId} onClick={run}><Play size={16} />Run load</button>
    </div>} />
    {runError && <State error={runError} />}
    {mode === 'mock' && <div className="notice">Fixture mode is read-only. Connect the disposable Oracle lab to run imports and benchmarks.</div>}
    <Panel title="Last load" subtitle="Progress and outcome for the most recent CSV batch">
      {batch ? <>
        <div className="load-status"><Badge status={batch.status} /><code>{batch.loadId}</code></div>
        <dl className="load-metrics">
          <div><dt>Rows processed</dt><dd>{number(batch.rowsProcessed)}</dd></div>
          <div><dt>Rows rejected</dt><dd>{number(batch.rowsRejected)}</dd></div>
          <div><dt>Duration</dt><dd>{batch.durationSeconds == null ? '—' : number(batch.durationSeconds) + ' s'}</dd></div>
          <div><dt>Rows per second</dt><dd>{number(batch.rowsPerSecond)}</dd></div>
        </dl>
        <div className="batch-meta"><span>Started {date(batch.startedAt, true)} UTC</span>
          <span>{batch.finishedAt ? 'Finished ' + date(batch.finishedAt, true) + ' UTC' : 'In progress'}</span></div>
        {batch.errorMessage && <State error={batch.errorMessage} />}
      </> : data ? <State idle={activeId ? 'Waiting for the first progress update.' : 'No load batches have been recorded.'} /> : <State error={error} />}
      <div className="last-batch"><strong>Last successful batch</strong><code>{data?.lastSuccessfulBatch ?? '—'}</code></div>
    </Panel>
    <Panel title="Query execution timings" subtitle="Latest benchmark results for the last successful batch">
      {data?.queryTimings.length ? <Table caption="Query timings" columns={['Query', 'Runtime', 'Measured (UTC)']}>
        {data.queryTimings.map(timing => <tr key={timing.name}><td>{timing.name}</td>
          <td>{number(timing.durationMs)} ms</td><td>{date(timing.measuredAt, true)}</td></tr>)}
      </Table> : data ? <State idle="No query timings recorded for this batch." /> : <State error={error} />}
    </Panel>
  </>;
}
