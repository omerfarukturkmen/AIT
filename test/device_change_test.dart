import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/app_exception.dart';
import 'package:flutter_application_1/core/app_navigator.dart';
import 'package:flutter_application_1/core/device_id.dart';
import 'package:flutter_application_1/core/services/auth_service.dart';
import 'package:flutter_application_1/core/state/auth_store.dart';
import 'package:flutter_application_1/core/state/session_guard.dart';
import 'package:flutter_application_1/data/api_service.dart';
import 'package:flutter_application_1/features/auth/device_change_sheet.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

/// One device per account: sign-ins carry this device's id, a new device
/// asks for the e-mailed code, and a device the account left is signed out.
void main() {
  late List<http.Request> requests;
  late List<http.Response> replies;

  http.Response session() => http.Response(
    jsonEncode({
      'access_token': 'new-token',
      'user': {'id': 7, 'email': 'ayse@example.com', 'full_name': 'Ayse'},
    }),
    200,
  );

  http.Response deviceError(int status, String code) => http.Response(
    jsonEncode({
      'detail': {'code': code, 'message': 'Sunucu mesajı: $code'},
    }),
    status,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );

  Future<T> withServer<T>(Future<T> Function() body) => http.runWithClient(
    body,
    () => MockClient((request) async {
      requests.add(request);
      // Extra calls (e.g. the best-effort logout) get an empty answer.
      return replies.isEmpty ? http.Response('', 204) : replies.removeAt(0);
    }),
  );

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    DeviceId.resetForTest();
    requests = [];
    replies = [];
    AuthService.deviceChangePrompt = null;
    SessionGuard.openSignIn = null;
    SessionGuard.notice.value = null;
  });

  tearDown(() => AuthStore.session.value = null);

  test('sign-ins send the same device id every time', () async {
    replies = [session(), session()];
    await withServer(() async {
      await AuthService.login(email: 'a@b.co', password: 'guclu1234');
      DeviceId.resetForTest(); // as after an app restart
      await AuthService.login(email: 'a@b.co', password: 'guclu1234');
    });

    final ids = requests.map((r) => r.headers['X-Device-Id']).toList();
    expect(ids.first, isNotNull);
    expect(ids.first!.length, greaterThanOrEqualTo(16));
    expect(ids.last, ids.first);
    expect(requests.first.headers.containsKey('X-Device-Code'), isFalse);
  });

  test('without a prompt the device error reaches the form', () async {
    replies = [deviceError(403, 'device_change_required')];
    await expectLater(
      withServer(
        () => AuthService.login(email: 'a@b.co', password: 'guclu1234'),
      ),
      throwsA(
        isA<AppException>().having(
          (e) => e.kind,
          'kind',
          ErrorKind.deviceChangeRequired,
        ),
      ),
    );
  });

  test('the device limit has its own message', () {
    final error = AppException.fromStatus(
      403,
      null,
      AppException.parseDetail({'code': 'device_limit', 'message': 'x'}).$2,
    );
    expect(error.kind, ErrorKind.deviceLimit);
    expect(error.message(enL10n), enL10n.errorDeviceLimit);
  });

  testWidgets('a new device moves the account with the e-mailed code', (
    tester,
  ) async {
    AuthService.deviceChangePrompt = DeviceChangeSheet.prompt;
    await tester.pumpWidget(
      wrapApp(const Scaffold(body: SizedBox()), navigatorKey: AppNavigator.key),
    );

    replies = [
      deviceError(403, 'device_change_required'),
      deviceError(400, 'invalid_code'),
      session(),
    ];
    await withServer(() async {
      final pending = AuthService.login(email: 'a@b.co', password: 'guclu1234');
      await tester.pumpAndSettle();
      expect(find.text(trL10n.deviceChangeCodePrompt), findsOneWidget);

      await tester.enterText(find.byKey(const Key('device_code')), '111111');
      await tester.tap(find.byKey(const Key('device_submit')));
      await tester.pumpAndSettle();
      expect(find.text('Sunucu mesajı: invalid_code'), findsOneWidget);

      await tester.enterText(find.byKey(const Key('device_code')), '123456');
      await tester.tap(find.byKey(const Key('device_submit')));
      await tester.pump(const Duration(minutes: 2));
      await tester.pumpAndSettle();

      final signedIn = await pending;
      expect(signedIn.accessToken, 'new-token');
    });

    expect(requests.map((r) => r.headers['X-Device-Code']), [
      null,
      '111111',
      '123456',
    ]);
    expect(find.byType(DeviceChangeSheet), findsNothing);
  });

  test('a device the account moved away from is signed out', () async {
    signInForTest();
    var openedSignIn = false;
    SessionGuard.openSignIn = () => openedSignIn = true;
    replies = [deviceError(401, 'device_replaced')];

    await expectLater(
      withServer(() => ApiService.fetchHistory()),
      throwsA(isA<AppException>()),
    );
    await pumpEventQueue();

    expect(AuthStore.session.value, isNull);
    expect(openedSignIn, isTrue);
    final notice = SessionGuard.takeNotice();
    expect(notice?.kind, ErrorKind.deviceReplaced);
    expect(SessionGuard.takeNotice(), isNull);
  });
}
