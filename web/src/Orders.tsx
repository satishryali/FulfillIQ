import { ArrowLeft, ArrowUpRight, Search } from 'lucide-react';
import { useState } from 'react';
import type { FormEvent } from 'react';
import { deliveryStatuses, orderStatuses } from '../../api/src/contracts.ts';
import type { OrderDetail as Detail, OrderPage } from '../../api/src/contracts.ts';
import { date, label, money, shortId, useApi } from './api.ts';
import { Badge, PageHeader, Pager, Panel, State, Table } from './ui.tsx';

const idFields = [
  { name: 'orderId', label: 'Order ID' },
  { name: 'customerId', label: 'Customer ID' },
  { name: 'sellerId', label: 'Seller ID' },
];

export function Orders({ initialSearch }: { initialSearch: string }) {
  const [criteria, setCriteria] = useState(initialSearch);
  const [page, setPage] = useState(1);
  const params = new URLSearchParams(criteria);
  params.set('page', String(page));
  const initial = new URLSearchParams(initialSearch);
  const { data, error } = useApi<OrderPage>('/orders?' + params);
  function search(event: FormEvent<HTMLFormElement>) {
    event.preventDefault();
    const next = new URLSearchParams();
    for (const [name, value] of new FormData(event.currentTarget)) {
      const text = String(value).trim();
      if (text) next.set(name, text);
    }
    setCriteria(next.toString());
    setPage(1);
  }
  return <>
    <PageHeader title="Order search" description="Find orders and inspect their fulfillment, payments, and reviews." />
    <Panel title="Filters">
      <form className="filters" onSubmit={search}>
        {idFields.map(field => <label key={field.name}>{field.label}
          <input name={field.name} defaultValue={initial.get(field.name) ?? ''} placeholder="32-character ID" />
        </label>)}
        <label>Order status<select name="status" defaultValue={initial.get('status') ?? ''}><option value="">All statuses</option>
          {orderStatuses.map(status => <option key={status} value={status}>{label(status)}</option>)}
        </select></label>
        <label>Delivery status<select name="deliveryStatus" defaultValue={initial.get('deliveryStatus') ?? ''}><option value="">All outcomes</option>
          {deliveryStatuses.map(status => <option key={status} value={status}>{label(status)}</option>)}
        </select></label>
        <label>Purchased from<input name="from" type="date" defaultValue={initial.get('from') ?? ''} /></label>
        <label>Purchased through<input name="to" type="date" defaultValue={initial.get('to') ?? ''} /></label>
        <div className="filter-actions"><button type="submit" className="button primary"><Search size={16} />Search</button>
          <button type="reset" className="button" onClick={() => { setCriteria(initialSearch); setPage(1); }}>Reset</button></div>
      </form>
    </Panel>
    <Panel title="Matching orders">
      {data ? <>
        {data.orders.length ? <Table caption="Order search results" columns={['Order ID', 'Customer ID', 'Purchased', 'Status', 'Delivery', 'Paid']}>
          {data.orders.map(order => <tr key={order.orderId}>
            <td><a className="inline-link mono" href={'#orders/' + order.orderId} title={order.orderId}>{shortId(order.orderId)}<ArrowUpRight size={14} /></a></td>
            <td className="mono" title={order.customerId}>{shortId(order.customerId)}</td>
            <td>{date(order.purchasedAt)}</td><td><Badge status={order.status} /></td>
            <td><Badge status={order.deliveryStatus} /></td><td>{money(order.paymentTotal)}</td>
          </tr>)}
        </Table> : <State idle="No orders matched the selected filters." />}
        <Pager {...data} onPage={setPage} />
      </> : <State error={error} />}
    </Panel>
  </>;
}

export function OrderDetail({ id }: { id: string }) {
  const { data, error } = useApi<Detail>('/orders/' + encodeURIComponent(id));
  return <>
    <a className="inline-link back" href="#orders"><ArrowLeft size={16} /> Back to order search</a>
    <PageHeader title="Order details" description={id} action={data && <div className="status-pair"><Badge status={data.status} /><Badge status={data.deliveryStatus} /></div>} />
    {data ? <OrderContent data={data} /> : <State error={error} />}
  </>;
}

function OrderContent({ data }: { data: Detail }) {
  return <>
    <Panel title="Delivery timeline">
      <ol className="timeline">{([
        ['Purchased', data.purchasedAt], ['Approved', data.approvedAt], ['Carrier pickup', data.carrierPickupAt],
        ['Delivered', data.deliveredAt], ['Estimated delivery', data.estimatedAt],
      ] as const).map(([name, timestamp]) => <li key={name}><i className={timestamp ? 'recorded' : ''} /><strong>{name}</strong><span>{date(timestamp, true)}</span></li>)}</ol>
    </Panel>
    <div className="overview-grid equal">
      <Panel title="Customer"><div className="detail-block">
        <strong className="location">{data.customer.city}, {data.customer.state} · {data.customer.zip}</strong>
        <small>Customer ID</small><code>{data.customer.id}</code>
        <small>Unique customer ID</small><code>{data.customer.uniqueId}</code>
      </div></Panel>
      <Panel title="Sellers">
        {data.sellers.length ? data.sellers.map(seller => <div className="detail-block" key={seller.id}>
          <strong className="location">{seller.city}, {seller.state} · {seller.zip}</strong><code>{seller.id}</code>
        </div>) : <State idle="No sellers recorded." />}
      </Panel>
    </div>
    <Panel title="Order items">
      {data.items.length ? <Table caption="Order items" columns={['Item', 'Product', 'Seller', 'Category', 'Ship by', 'Price', 'Freight']}>
        {data.items.map(item => <tr key={item.itemId}><td>{item.itemId}</td>
          <td className="mono" title={item.productId}>{shortId(item.productId)}</td>
          <td className="mono" title={item.sellerId}>{shortId(item.sellerId)}</td>
          <td>{item.category ? label(item.category) : '—'}</td><td>{date(item.shippingLimitAt, true)}</td>
          <td>{money(item.price)}</td><td>{money(item.freight)}</td>
        </tr>)}
      </Table> : <State idle="No items recorded." />}
    </Panel>
    <div className="overview-grid equal">
      <Panel title="Payments">
        {data.payments.length ? <Table caption="Payments" columns={['Payment', 'Method', 'Installments', 'Value']}>
          {data.payments.map(payment => <tr key={payment.sequence}><td>{payment.sequence}</td><td>{label(payment.type)}</td>
            <td>{payment.installments}</td><td>{money(payment.value)}</td></tr>)}
        </Table> : <State idle="No payments recorded." />}
      </Panel>
      <Panel title="Reviews">
        {data.reviews.length ? <ul className="reviews">{data.reviews.map(review => <li key={review.id}>
          <strong>{review.score} / 5{review.title && ' · ' + review.title}</strong>
          {review.message && <p>{review.message}</p>}
          <small>Created {date(review.createdAt)} · Answered {date(review.answeredAt)}</small>
        </li>)}</ul> : <State idle="No reviews recorded." />}
      </Panel>
    </div>
  </>;
}
