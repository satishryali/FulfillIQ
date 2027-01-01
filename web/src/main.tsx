import { Activity, Boxes, Database, Layers3, LayoutDashboard, ListFilter, Store } from 'lucide-react';
import { useEffect, useState } from 'react';
import { createRoot } from 'react-dom/client';
import { Dashboard } from './Dashboard.tsx';
import { OrderDetail, Orders } from './Orders.tsx';
import { Products, Sellers } from './Analytics.tsx';
import { Performance } from './Performance.tsx';
import { useApi } from './api.ts';
import './styles.css';

const navigation = [
  { href: 'overview', title: 'Overview', icon: LayoutDashboard },
  { href: 'orders', title: 'Order search', icon: ListFilter },
  { href: 'sellers', title: 'Seller performance', icon: Store },
  { href: 'products', title: 'Product analytics', icon: Boxes },
  { href: 'performance', title: 'Load & performance', icon: Activity },
];

function App() {
  const [hash, setHash] = useState(location.hash.slice(1));
  const health = useApi<{ mode: 'mock' | 'oracle' }>('/health');
  useEffect(() => {
    function navigate() {
      setHash(location.hash.slice(1));
      window.scrollTo(0, 0);
    }
    window.addEventListener('hashchange', navigate);
    return () => window.removeEventListener('hashchange', navigate);
  }, []);

  const [path, search = ''] = hash.split('?');
  const [section, id] = path.split('/');
  const page = navigation.find(item => item.href === section) ?? navigation[0];
  const mode = health.data?.mode;
  return <div className="shell">
    <a className="skip-link" href="#main-content" onClick={event => { event.preventDefault(); document.getElementById('main-content')?.focus(); }}>Skip to content</a>
    <aside className="sidebar">
      <a className="brand" href="#overview"><span><Layers3 size={23} strokeWidth={2} /></span>Fulfill<span className="brand-iq">IQ</span></a>
      <nav aria-label="Main navigation">
        {navigation.map(({ href, title, icon: Icon }) => <a key={href} href={'#' + href} aria-current={page.href === href ? 'page' : undefined}>
          <Icon size={19} strokeWidth={1.7} /><span>{title}</span>
        </a>)}
      </nav>
      <div className="sidebar-foot"><Database size={16} /><span>{mode === 'mock' ? 'Test fixture' : mode === 'oracle' ? 'Oracle lab' : 'Local workspace'}</span></div>
    </aside>
    <div className="workspace">
      <div className="topbar"><span>Fulfillment intelligence</span><span className={'source ' + (health.error ? 'offline' : '')}><i />
        {health.error ? 'API unavailable' : mode === 'mock' ? 'Fixture mode' : mode === 'oracle' ? 'Oracle connected' : 'Connecting'}
      </span></div>
      <main id="main-content" tabIndex={-1}>
        {page.href === 'orders' ? id ? <OrderDetail key={id} id={id} /> : <Orders key={search} initialSearch={search} />
          : page.href === 'sellers' ? <Sellers />
          : page.href === 'products' ? <Products />
          : page.href === 'performance' ? <Performance mode={mode} />
          : <Dashboard />}
      </main>
    </div>
  </div>;
}

createRoot(document.getElementById('root')!).render(<App />);
