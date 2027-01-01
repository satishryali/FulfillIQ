export const orderStatuses = ['created', 'approved', 'processing', 'invoiced', 'shipped', 'delivered', 'unavailable', 'canceled'] as const;
export const deliveryStatuses = ['on_time', 'delayed', 'pending', 'cancelled'] as const;
export type OrderStatus = typeof orderStatuses[number];
export type DeliveryStatus = typeof deliveryStatuses[number];

export interface Paging { page: number; pageSize: number }
export interface OrderFilters extends Paging {
  orderId: string | null;
  customerId: string | null;
  sellerId: string | null;
  status: OrderStatus | null;
  deliveryStatus: DeliveryStatus | null;
  from: string | null;
  to: string | null;
}
export interface OrderRow {
  orderId: string;
  customerId: string;
  status: OrderStatus;
  purchasedAt: string;
  deliveryStatus: DeliveryStatus;
  paymentTotal: number;
}
export interface Location { id: string; zip: string; city: string; state: string }
export interface OrderDetail extends Omit<OrderRow, 'customerId' | 'paymentTotal'> {
  approvedAt: string | null;
  carrierPickupAt: string | null;
  deliveredAt: string | null;
  estimatedAt: string;
  customer: Location & { uniqueId: string };
  sellers: Location[];
  items: { itemId: number; productId: string; sellerId: string; category: string | null; shippingLimitAt: string; price: number; freight: number }[];
  payments: { sequence: number; type: string; installments: number; value: number }[];
  reviews: { id: string; score: number; title: string | null; message: string | null; createdAt: string; answeredAt: string }[];
}
interface SellerRank { sellerId: string; city: string; state: string; orderCount: number }
export interface Seller extends SellerRank {
  revenue: number;
  freight: number;
  averageDelayDays: number | null;
  averageReviewScore: number | null;
  cancellationRate: number | null;
}
export interface Dashboard {
  totalOrders: number;
  totalRevenue: number;
  deliveredOrders: number;
  delayedOrders: number;
  cancelledOrders: number;
  averageDeliveryDays: number | null;
  averageReviewScore: number | null;
  topSellers: (SellerRank & { revenue: number })[];
  worstSellers: (SellerRank & { delayedOrders: number; deliveredOrders: number; averageDelayDays: number | null })[];
}
export interface Categories {
  freightPercentage: number | null;
  categories: { category: string; units: number; revenue: number; averageReviewScore: number | null; freightPercentage: number | null }[];
  monthlyRevenue: { month: string; revenue: number }[];
  topProducts: { productId: string; category: string; units: number; revenue: number }[];
}
export interface LoadStatus {
  loadId: string;
  status: 'running' | 'succeeded' | 'failed';
  startedAt: string;
  finishedAt: string | null;
  rowsProcessed: number;
  rowsRejected: number;
  durationSeconds: number | null;
  rowsPerSecond: number | null;
  errorMessage: string | null;
}
export interface Performance {
  lastLoad: LoadStatus | null;
  lastSuccessfulBatch: string | null;
  queryTimings: { name: string; durationMs: number; measuredAt: string }[];
}
export type OrderPage = Paging & { total: number; orders: OrderRow[] };
export type SellerPage = Paging & { total: number; sellers: Seller[] };
export interface Repository {
  mode: 'mock' | 'oracle';
  summary(): Promise<Dashboard>;
  orders(filters: OrderFilters): Promise<OrderPage>;
  detail(orderId: string): Promise<OrderDetail | null>;
  sellers(paging: Paging): Promise<SellerPage>;
  categories(): Promise<Categories>;
  performance(): Promise<Performance>;
  loadStatus(loadId: string): Promise<LoadStatus | null>;
}
