import { http } from '@kit.NetworkKit';
import { image } from '@kit.ImageKit';
import { util } from '@kit.ArkTS';
import { BusinessError } from '@kit.BasicServicesKit';
import { Config } from './Config';

/** 取码结果：要么拿到图片字节，要么拿到一句可读的失败原因。 */
export class QrResponse {
  ok: boolean = false;
  status: number = 0;
  message: string = '';
  buffer: ArrayBuffer | null = null;
}

function ua(): Record<string, string> {
  const header: Record<string, string> = {};
  header['User-Agent'] = 'MaimaiHelper-HarmonyOS/' + Config.VERSION;
  header['Accept'] = 'image/*';
  header['Connection'] = 'close';
  return header;
}

/** GET {base}?token=xxx，服务端直接返回二维码图片。 */
export async function requestQr(url: string): Promise<QrResponse> {
  const out = new QrResponse();
  const client = http.createHttp();
  try {
    const res = await client.request(url, {
      method: http.RequestMethod.GET,
      expectDataType: http.HttpDataType.ARRAY_BUFFER,
      connectTimeout: 5000,
      readTimeout: 20000,
      header: ua()
    });
    out.status = res.responseCode;
    if (res.responseCode === 200) {
      out.ok = true;
      out.buffer = res.result as ArrayBuffer;
    } else {
      out.message = 'HTTP ' + res.responseCode;
    }
  } catch (err) {
    const e = err as BusinessError;
    out.message = e.message === undefined ? 'network error' : e.message;
  } finally {
    client.destroy();
  }
  return out;
}

/** 取一段纯文本（状态接口用）。 */
export async function requestText(url: string): Promise<string> {
  const client = http.createHttp();
  try {
    const res = await client.request(url, {
      method: http.RequestMethod.GET,
      expectDataType: http.HttpDataType.STRING,
      connectTimeout: 6000,
      readTimeout: 12000,
      header: ua()
    });
    if (res.responseCode !== 200) {
      throw new Error('HTTP ' + res.responseCode);
    }
    return res.result as string;
  } finally {
    client.destroy();
  }
}

/** 图片字节转 base64，交给 Image 直接显示（比传 PixelMap 跨组件更稳）。 */
export function toBase64(buffer: ArrayBuffer): string {
  const bytes = new Uint8Array(buffer);
  const helper = new util.Base64Helper();
  return helper.encodeToStringSync(bytes);
}

/** 解析二维码需要 PixelMap。 */
export async function toPixelMap(buffer: ArrayBuffer): Promise<image.PixelMap | null> {
  try {
    const source = image.createImageSource(buffer);
    const pm = await source.createPixelMap();
    return pm;
  } catch (err) {
    return null;
  }
}
