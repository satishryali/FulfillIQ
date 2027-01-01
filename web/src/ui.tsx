import type { ReactNode } from 'react';
import { ChevronLeft, ChevronRight, CircleAlert, LoaderCircle } from 'lucide-react';
import { label } from './api.ts';

export function PageHeader({ title, description, action }: { title: string; description: string; action?: ReactNode }) {
  return <header className="page-header"><div><h1>{title}</h1><p>{description}</p></div>{action}</header>;
}

export function Panel({ title, subtitle, children }: { title: string; subtitle?: string; children: ReactNode }) {
  return <section className="panel">
    <div className="panel-heading"><h2>{title}</h2>{subtitle && <p>{subtitle}</p>}</div>
    {children}
  </section>;
}

export function State({ error, idle }: { error?: string; idle?: string }) {
  return error ? <div className="state error" role="alert"><CircleAlert size={18} />{error}</div>
    : idle ? <div className="state">{idle}</div>
    : <div className="state" role="status"><LoaderCircle className="spinner" size={18} />Loading…</div>;
}

export function Badge({ status }: { status: string }) {
  return <span className={'badge status-' + status}>{label(status)}</span>;
}

export function Table({ caption, columns, children }: { caption: string; columns: string[]; children: ReactNode }) {
  return <div className="table-wrap" role="region" aria-label={caption} tabIndex={0}>
    <table><caption className="sr-only">{caption}</caption>
      <thead><tr>{columns.map(column => <th key={column} scope="col">{column}</th>)}</tr></thead>
      <tbody>{children}</tbody>
    </table>
  </div>;
}

export function Pager({ page, pageSize, total, onPage }: { page: number; pageSize: number; total: number; onPage: (page: number) => void }) {
  const pages = Math.max(1, Math.ceil(total / pageSize));
  return <div className="pager">
    <span>{total.toLocaleString('en-US')} {total === 1 ? 'result' : 'results'} · Page {page} of {pages}</span>
    <div>
      <button type="button" className="button icon" disabled={page <= 1} onClick={() => onPage(page - 1)} aria-label="Previous page"><ChevronLeft size={17} /></button>
      <button type="button" className="button icon" disabled={page >= pages} onClick={() => onPage(page + 1)} aria-label="Next page"><ChevronRight size={17} /></button>
    </div>
  </div>;
}
