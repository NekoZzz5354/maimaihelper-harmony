/** 秒 → mm:ss，超过一小时自动带上小时位。 */
export function fmtClock(totalSeconds: number): string {
  let s = Math.max(0, Math.floor(totalSeconds));
  const h = Math.floor(s / 3600);
  s = s - h * 3600;
  const m = Math.floor(s / 60);
  const sec = s - m * 60;
  const mm = m < 10 ? '0' + m : '' + m;
  const ss = sec < 10 ? '0' + sec : '' + sec;
  if (h > 0) {
    const hh = h < 10 ? '0' + h : '' + h;
    return hh + ':' + mm + ':' + ss;
  }
  return mm + ':' + ss;
}

/** 时间戳 → HH:mm:ss。 */
export function fmtTime(timestamp: number): string {
  const d = new Date(timestamp);
  const h = d.getHours() < 10 ? '0' + d.getHours() : '' + d.getHours();
  const m = d.getMinutes() < 10 ? '0' + d.getMinutes() : '' + d.getMinutes();
  const s = d.getSeconds() < 10 ? '0' + d.getSeconds() : '' + d.getSeconds();
  return h + ':' + m + ':' + s;
}

/** 只接受 http/https，别让用户误填 IP 端口以外的协议。 */
export function isHttpUrl(text: string): boolean {
  const t = text.trim().toLowerCase();
  return t.startsWith('http://') || t.startsWith('https://');
}
