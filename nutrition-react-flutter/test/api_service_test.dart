import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nutrition_react/services/api_service.dart';

void main() {
  // Server accepts the connection but never answers: the call must still end,
  // so the login spinner cannot hang forever.
  testWidgets('login fails with a timeout when the server never answers',
      (tester) async {
    await http.runWithClient(() async {
      Object? error;
      ApiService().login('a@b.co', 'secret123').catchError((Object e) {
        error = e;
      });
      await tester.pump(const Duration(seconds: 16));
      expect(error, isA<TimeoutException>());
    }, () => MockClient((_) => Completer<http.Response>().future));
  });
}
