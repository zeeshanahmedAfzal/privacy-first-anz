import 'dart:js' as js;
import 'dart:js_util' as js_util;

Future<Map<String, dynamic>> callSelectMobileContact() async {
  try {
    if (js.context.hasProperty('selectMobileContact')) {
      final promise = js.context.callMethod('selectMobileContact');
      final result = await js_util.promiseToFuture(promise);
      return {
        'success': js_util.getProperty(result, 'success') ?? false,
        'name': js_util.getProperty(result, 'name') ?? '',
        'tel': js_util.getProperty(result, 'tel') ?? '',
        'error': js_util.getProperty(result, 'error') ?? '',
      };
    }
  } catch (e) {
    return {'success': false, 'error': e.toString()};
  }
  return {'success': false, 'error': 'API not supported'};
}
