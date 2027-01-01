import { ArrowDownRight, ArrowRight, Banknote, CircleCheck, Clock3, Package, Star, TimerReset, XCircle } from 'lucide-react';
import type { CSSProperties } from 'react';
import type { Dashboard as Summary } from '../../api/src/contracts.ts';
import { money, number, useApi } from './api.ts';
import { PageHeader, Panel, State } from './ui.tsx';

export function Dashboard() {
  const { data, error } = useApi<Summary>('/dashboard/summary');
  return <>
    <PageHeader title="Operations overview" description="Track order flow, delivery reliability, and seller performance." action={<a className="button" href="#orders">Explore orders <ArrowRight size={16} /></a>} />
    {data ? <DashboardData data={data} /> : <State error={error} />}
  </>;
}

function DashboardData({ data }: { data: Summary }) {
  const counts = [
    { label: 'On time', value: Math.max(0, data.deliveredOrders - data.delayedOrders), color: 'var(--teal)' },
    { label: 'Delayed', value: data.delayedOrders, color: 'var(--amber)' },
    { label: 'Cancelled', value: data.cancelledOrders, color: 'var(--red)' },
    { label: 'Pending', value: Math.max(0, data.totalOrders - data.deliveredOrders - data.cancelledOrders), color: 'var(--neutral-chart)' },
  ];
  let cumulative = 0;
  const segments = counts.map(({ value, color }) => {
    const start = cumulative;
    cumulative += value / (data.totalOrders || 1) * 100;
    return color + ' ' + start + '% ' + cumulative + '%';
  }).join(', ');
  const metrics = [
    { title: 'Total orders', value: number(data.totalOrders), icon: Package, tone: 'teal' },
    { title: 'Total revenue', value: money(data.totalRevenue), icon: Banknote, tone: 'teal' },
    { title: 'Delivered orders', value: number(data.deliveredOrders), icon: CircleCheck, tone: 'teal' },
    { title: 'Delayed orders', value: number(data.delayedOrders), icon: Clock3, tone: 'amber' },
    { title: 'Cancelled orders', value: number(data.cancelledOrders), icon: XCircle, tone: 'red' },
    { title: 'Average delivery', value: data.averageDeliveryDays == null ? '—' : number(data.averageDeliveryDays) + ' days', icon: TimerReset, tone: 'blue' },
    { title: 'Average review', value: data.averageReviewScore == null ? '—' : number(data.averageReviewScore) + ' / 5', icon: Star, tone: 'amber' },
  ];
  const maxRevenue = Math.max(1, ...data.topSellers.map(seller => seller.revenue));
  return <>
    <div className="metrics">
      {metrics.map(({ title, value, icon: Icon, tone }) => <section className="metric" key={title}>
        <span className={'metric-icon ' + tone}><Icon size={18} strokeWidth={1.8} /></span>
        <div className="metric-label">{title}</div><strong>{value}</strong>
      </section>)}
    </div>
    <div className="overview-grid">
      <Panel title="Delivery outcomes" subtitle="Order count by fulfillment outcome">
        <div className="delivery-chart">
          <div className="donut" style={{ '--chart-background': data.totalOrders ? 'conic-gradient(' + segments + ')' : 'var(--neutral-chart)' } as CSSProperties} aria-hidden="true">
            <div><strong>{number(data.totalOrders)}</strong><span>Total orders</span></div>
          </div>
          <ul className="legend">{counts.map(item => <li key={item.label}><i style={{ background: item.color }} /><span>{item.label}</span><b>{number(item.value)}</b></li>)}</ul>
        </div>
      </Panel>
      <Panel title="Top sellers by revenue" subtitle="Ranked by item revenue, excluding freight">
        {data.topSellers.length ? <ul className="ranking">{data.topSellers.map(seller => <li key={seller.sellerId}>
          <div className="rank-line"><a href={'#orders?sellerId=' + seller.sellerId} title={seller.sellerId}>{seller.city}, {seller.state}</a><strong>{money(seller.revenue)}</strong></div>
          <div className="track"><div style={{ width: seller.revenue / maxRevenue * 100 + '%' }} /></div>
        </li>)}</ul> : <State idle="No seller revenue to report." />}
      </Panel>
    </div>
    <Panel title="Worst delivery performance" subtitle="Sellers ranked by share of delivered orders arriving late">
      {data.worstSellers.length ? <div className="risk-list">
        {data.worstSellers.map(seller => <a href={'#orders?sellerId=' + seller.sellerId} key={seller.sellerId}>
          <span className="metric-icon amber"><ArrowDownRight size={17} /></span>
          <span><strong className="location">{seller.city}, {seller.state}</strong><small>{number(seller.delayedOrders)} late of {number(seller.deliveredOrders)} delivered</small></span>
          <b>{number(seller.delayedOrders * 100 / seller.deliveredOrders)}%</b><ArrowRight size={15} />
        </a>)}
      </div> : <State idle="No completed deliveries to compare." />}
    </Panel>
  </>;
}
