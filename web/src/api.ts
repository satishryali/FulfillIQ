import { useEffect, useState } from 'react';

export async function request<T>(path: string, options?: RequestInit): Promise<T> {
  const response = await fetch('/api' + path, options);
  const body = await response.json();
  if (!response.ok) throw new Error(body.error ?? 'The request could not be completed.');
  return body as T;
}

export function useApi<T>(path: string, refresh = 0): { data?: T; error?: string } {
  const [result, setResult] = useState<{ key: string; data?: T; error?: string }>();
  const key = path + ':' + refresh;
  useEffect(() => {
    const controller = new AbortController();
    request<T>(path, { signal: controller.signal }).then(
      data => { if (!controller.signal.aborted) setResult({ key, data }); },
      (error: Error) => { if (!controller.signal.aborted) setResult({ key, error: error.message }); },
    );
    return () => controller.abort();
  }, [path, key]);
  return result?.key === key ? result : {};
}

export const number = (value: number | null | undefined) =>
  value == null ? '—' : new Intl.NumberFormat('en-US', { maximumFractionDigits: 2 }).format(value);

const currency = new Intl.NumberFormat('en-US', { style: 'currency', currency: 'BRL', maximumFractionDigits: 2 });
export const money = (value: number) => currency.format(value);
export const label = (value: string) => value.replaceAll('_', ' ').replace(/^./, char => char.toUpperCase());
export const shortId = (value: string) => value.slice(0, 8) + '…';
export function date(value: string | null, time = false) {
  if (!value) return '—';
  const day = value.slice(0, 10);
  const formatted = new Intl.DateTimeFormat('en-GB', { day: 'numeric', month: 'short', year: 'numeric', timeZone: 'UTC' })
    .format(new Date(day + 'T00:00:00Z'));
  return time && value.length >= 16 ? formatted + ', ' + value.slice(11, 16) : formatted;
}
