import { requestText } from './Net';
import { Config } from './Config';

interface RawBroadcast {
  msg?: string;
}

interface RawLatency {
  current_ms?: number;
  load_text?: string;
  volatility_text?: string;
}

interface RawReports {
  anomaly_count?: number;
  normal_count?: number;
}

interface RawService {
  key?: string;
  name?: string;
  state?: string;
  state_text?: string;
  duration_text?: string;
  latency?: number;
}

interface RawStatus {
  verdict?: string;
  verdict_text?: string;
  summary?: string;
  broadcast?: RawBroadcast;
  latency?: RawLatency;
  reports?: RawReports;
  services?: RawService[];
}

export class ServiceItem {
  key: string = '';
  name: string = '';
  state: string = 'nodata';
  stateText: string = '';
  duration: string = '';
  latency: number = -1;
}

export class StatusSnapshot {
  verdict: string = 'nodata';
  verdictText: string = '';
  summary: string = '';
  broadcast: string = '';
  currentMs: number = 0;
  loadText: string = '';
  volatilityText: string = '';
  anomalyCount: number = 0;
  normalCount: number = 0;
  updatedAt: number = 0;
  services: ServiceItem[] = [];
}

function pick(value: string | undefined, fallback: string): string {
  return value === undefined || value === null ? fallback : value;
}

/** 拉一次状态并拍平成一个可直接渲染的快照。 */
export async function fetchStatus(): Promise<StatusSnapshot> {
  const text = await requestText(Config.STATUS_ENDPOINT);
  const raw = JSON.parse(text) as RawStatus;
  const snap = new StatusSnapshot();
  snap.verdict = pick(raw.verdict, 'nodata');
  snap.verdictText = pick(raw.verdict_text, '');
  snap.summary = pick(raw.summary, '');
  const broadcast = raw.broadcast;
  if (broadcast !== undefined && broadcast !== null) {
    snap.broadcast = pick(broadcast.msg, '');
  }
  const latency = raw.latency;
  if (latency !== undefined && latency !== null) {
    snap.currentMs = latency.current_ms === undefined ? 0 : latency.current_ms;
    snap.loadText = pick(latency.load_text, '');
    snap.volatilityText = pick(latency.volatility_text, '');
  }
  const reports = raw.reports;
  if (reports !== undefined && reports !== null) {
    snap.anomalyCount = reports.anomaly_count === undefined ? 0 : reports.anomaly_count;
    snap.normalCount = reports.normal_count === undefined ? 0 : reports.normal_count;
  }
  const services = raw.services;
  if (services !== undefined && services !== null) {
    for (let i = 0; i < services.length; i++) {
      const item = services[i];
      const one = new ServiceItem();
      one.key = pick(item.key, '');
      one.name = pick(item.name, one.key);
      one.state = pick(item.state, 'nodata');
      one.stateText = pick(item.state_text, '');
      one.duration = pick(item.duration_text, '');
      one.latency = item.latency === undefined || item.latency === null ? -1 : item.latency;
      snap.services.push(one);
    }
  }
  snap.updatedAt = Date.now();
  return snap;
}

/** 状态色：正常绿、异常红、维护蓝、未知灰。 */
export function stateColor(state: string): Resource {
  // 服务端实际下发 ok / degraded / down / maintenance 这一组，
  // 同时兼容 normal / up / anomaly 这类写法
  if (state === 'ok' || state === 'normal' || state === 'up') {
    return $r('app.color.status_ok');
  }
  if (state === 'warn' || state === 'warning' || state === 'degraded') {
    return $r('app.color.status_warn');
  }
  if (state === 'anomaly' || state === 'down' || state === 'error') {
    return $r('app.color.status_error');
  }
  if (state === 'maintenance') {
    return $r('app.color.status_maint');
  }
  return $r('app.color.text_secondary');
}
