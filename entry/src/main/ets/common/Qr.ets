import { detectBarcode, scanBarcode, scanCore } from '@kit.ScanKit';
import { fileIo } from '@kit.CoreFileKit';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';

/**
 * 本机识别二维码。
 *
 * <p>用系统自带的 Scan Kit（HarmonyOS NEXT 内置），不装第三方库，
 * 也不把图片上传出去——二维码里带的是登录票据，能不出本机就不出。
 *
 * <p>Scan Kit 的图像识别接口只吃文件 URI，所以先把取到的 PNG 字节落到
 * 应用缓存目录，识别完立刻删掉，不在磁盘上留票据。
 */
export async function decodeQr(buffer: ArrayBuffer, ctx: common.UIAbilityContext): Promise<string> {
  // 少数设备（无 Scan Kit 的平板 / 模拟器）没有这个能力，直接返回空串走失败提示
  if (!canIUse('SystemCapability.Multimedia.Scan.ScanBarcode')) {
    return '';
  }
  const path: string = ctx.cacheDir + '/maimai-decode-' + Date.now().toString() + '.png';
  try {
    const file = fileIo.openSync(path,
      fileIo.OpenMode.CREATE | fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.TRUNC);
    try {
      fileIo.writeSync(file.fd, buffer);
    } finally {
      fileIo.closeSync(file);
    }
    const results: scanBarcode.ScanResult[] = await detectBarcode.decode(
      { uri: 'file://' + path },
      { scanTypes: [scanCore.ScanType.ALL] });
    if (results.length > 0) {
      const value: string = results[0].originalValue;
      return value === undefined || value === null ? '' : value;
    }
  } catch (err) {
    // 图太糊、无码、或系统没装 Scan Kit：交给调用方提示，不抛给界面
    const e = err as BusinessError;
    console.warn('decodeQr failed: ' + (e.message === undefined ? 'unknown' : e.message));
  } finally {
    try {
      if (fileIo.accessSync(path)) {
        fileIo.unlinkSync(path);
      }
    } catch (ignored) {
    }
  }
  return '';
}
