import 'dart:convert';
import 'package:http/http.dart' as http;
import '../constants/iap_constants.dart';
import 'storage_service.dart';

class IapConfigService {
  final http.Client? client;
  IapConfigService({this.client});
  static const cacheKey = 'ol_iap_remote_config';
  bool isBillingDisabled = false;
  Future<void> fetch() async {
    try {
      final cached = await StorageService.instance.getData(cacheKey);
      if (cached != null) isBillingDisabled = _disabled(cached['disable']);
    } catch (_) {
      /* Ignore an invalid cache without changing journal data. */
    }
    final transport = client ?? http.Client();
    try {
      final response = await transport
          .get(Uri.parse(IapConstants.remoteConfigUrl))
          .timeout(IapConstants.configTimeout);
      if (response.statusCode != 200) return;
      final body = jsonDecode(response.body);
      if (body is! Map<String, dynamic> || !body.containsKey('disable')) return;
      isBillingDisabled = _disabled(body['disable']);
      await StorageService.instance.saveData(cacheKey, {
        'disable': isBillingDisabled ? 1 : 0,
      });
    } catch (_) {
      /* Cached shop availability continues to work offline. */
    } finally {
      if (client == null) transport.close();
    }
  }

  bool _disabled(dynamic value) => value == 1 || value == '1' || value == true;
}
