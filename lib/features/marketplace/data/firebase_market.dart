import 'dart:convert';

import 'package:http/http.dart' as http;

import '../domain/market.dart';

class FirebaseMarket implements Market {
  const FirebaseMarket(this.endpoint, this.token);
  final Uri endpoint;
  final Future<String?> Function() token;
  @override
  Future<RecordData> call(String action, [RecordData fields = const {}]) async {
    try {
      final bearer = action == "photo" ? null : await token();
      if (bearer == null && action != "photo") {
        throw const MarketError('Sign in again to continue.');
      }
      final response = await http
          .post(
            endpoint,
            headers: {
              'Content-Type': 'application/json',
              if (bearer != null) 'Authorization': 'Bearer $bearer',
            },
            body: jsonEncode({...fields, 'action': action}),
          )
          .timeout(const Duration(seconds: 15));
      final data = jsonDecode(utf8.decode(response.bodyBytes)) as RecordData;
      if (response.statusCode == 200) return data;
      throw MarketError(switch (data['code']) {
        'denied' => 'You don’t have access to this action. Check your account or contact support.',
        'signedOut' => 'Sign in again to continue.',
        'changed' => 'The terms changed. Reopen the session to review them.',
        'unavailable' =>
          'That time is no longer available. Choose another opening.',
        'paymentsClosed' => 'Online payment isn’t open yet.',
        'activeBookings' => 'You still have an open request or session. Finish or cancel it first.',
        'input' => 'Check the details and try again.',
        _ => 'This may have changed. Refresh and check the latest status.',
      });
    } on MarketError {
      rethrow;
    } on Object {
      throw const MarketError(
        'Couldn’t reach the service. Check your connection and refresh.',
      );
    }
  }
}
