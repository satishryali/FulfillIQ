import { useState } from 'react';
import type { Categories, SellerPage } from '../../api/src/contracts.ts';
import { label, money, number, shortId, useApi } from './api.ts';
import { PageHeader, Pager, Panel, State, Table } from './ui.tsx';

const percent = (value: number | null) => value == null ? '—' : number(value) + '%';

export function Sellers() {
  const [page, setPage] = useState(1);
  const { data, error } = useApi<SellerPage>('/sellers/performance?page=' + page);
  return <>
    <PageHeader title="Seller performance" description="Compare fulfillment reliability, revenue, freight, and customer feedback by seller." />
    <Panel title="Seller scorecard" subtitle="Ranked by item revenue">
      {data ? <>
        {data.sellers.length ? <Table caption="Seller scorecard" columns={['Seller ID', 'Location', 'Orders', 'Revenue', 'Avg. delay (days)', 'Avg. review', 'Freight', 'Cancellation rate']}>
          {data.sellers.map(seller => <tr key={seller.sellerId}>
            <td><a className="inline-link mono" href={'#orders?sellerId=' + seller.sellerId} title={seller.sellerId}>{shortId(seller.sellerId)}</a></td>
            <td className="location">{seller.city}, {seller.state}</td><td>{number(seller.orderCount)}</td>
            <td>{money(seller.revenue)}</td><td>{number(seller.averageDelayDays)}</td><td>{number(seller.averageReviewScore)}</td>
            <td>{money(seller.freight)}</td><td>{percent(seller.cancellationRate)}</td>
          </tr>)}
        </Table> : <State idle="No sellers to report." />}
        <Pager {...data} onPage={setPage} />
      </> : <State error={error} />}
    </Panel>
  </>;
}

export function Products() {
  const { data, error } = useApi<Categories>('/products/categories');
  return <>
    <PageHeader title="Product analytics" description="Explore category sales, monthly revenue, and the share spent on freight." />
    {data ? <ProductContent data={data} /> : <State error={error} />}
  </>;
}

function ProductContent({ data }: { data: Categories }) {
  const highest = Math.max(1, ...data.monthlyRevenue.map(entry => entry.revenue));
  return <>
    <div className="overview-grid product-grid">
      <Panel title="Monthly item revenue">
        {data.monthlyRevenue.length ? <div className="monthly">
          {data.monthlyRevenue.map(entry => <div key={entry.month}>
            <span>{entry.month}</span><div className="track"><div style={{ width: entry.revenue / highest * 100 + '%' }} /></div><b>{money(entry.revenue)}</b>
          </div>)}
        </div> : <State idle="No recorded revenue." />}
      </Panel>
      <Panel title="Freight share" subtitle="Freight as a percentage of merchandise plus freight">
        <div className="freight-value">{percent(data.freightPercentage)}</div>
      </Panel>
    </div>
    <Panel title="Category sales">
      {data.categories.length ? <Table caption="Category sales" columns={['Category', 'Units', 'Revenue', 'Avg. review', 'Freight share']}>
        {data.categories.map(category => <tr key={category.category}>
          <td>{label(category.category)}</td><td>{number(category.units)}</td><td>{money(category.revenue)}</td>
          <td>{number(category.averageReviewScore)}</td><td>{percent(category.freightPercentage)}</td>
        </tr>)}
      </Table> : <State idle="No category sales to report." />}
    </Panel>
    <Panel title="Top products" subtitle="Ranked by item revenue">
      {data.topProducts.length ? <Table caption="Top products" columns={['Product ID', 'Category', 'Units', 'Revenue']}>
        {data.topProducts.map(product => <tr key={product.productId}>
          <td className="mono">{product.productId}</td><td>{label(product.category)}</td>
          <td>{number(product.units)}</td><td>{money(product.revenue)}</td>
        </tr>)}
      </Table> : <State idle="No products to report." />}
    </Panel>
  </>;
}
