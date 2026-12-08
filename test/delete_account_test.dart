import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/state/auth_store.dart';
import 'package:flutter_application_1/features/settings/settings_page.dart';
import 'package:flutter_application_1/models/auth_session_model.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

/// "Delete account" must ask for the password, or for an e-mailed code when
/// the account has none (Google/Apple), before anything is deleted.
void main() {
  late List<http.Request> requests;
  late http.Response Function(http.Request) reply;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    requests = [];
    reply = (_) => http.Response('{}', 200);
  });

  tearDown(() => AuthStore.session.value = null);

  Future<void> withServer(Future<void> Function() body) => http.runWithClient(
    body,
    () => MockClient((request) async {
      requests.add(request);
      return reply(request);
    }),
  );

  Future<void> openDeleteSheet(WidgetTester tester) async {
    setScreenSize(tester, const Size(430, 2000));
    await tester.pumpWidget(wrapApp(const SettingsPage()));
    await tester.pumpAndSettle();
    final tile = find.byKey(const Key('settings_delete_account'));
    await tester.ensureVisible(tile);
    await tester.tap(tile);
    await tester.pumpAndSettle();
  }

  Iterable<http.Request> deletes() =>
      requests.where((r) => r.method == 'DELETE' && r.url.path == '/auth/me');

  testWidgets('password account: deletes only with the password', (
    tester,
  ) async {
    signInForTest();
    await withServer(() async {
      await openDeleteSheet(tester);
      expect(find.text(trL10n.settingsDeletePasswordPrompt), findsOneWidget);

      // Empty password: nothing is sent.
      await tester.tap(find.byKey(const Key('delete_submit')));
      await tester.pumpAndSettle();
      expect(deletes(), isEmpty);

      // Wrong password: the server refuses, the user stays signed in.
      reply = (_) => http.Response(
        jsonEncode({'detail': 'Şifre hatalı.'}),
        400,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
      await tester.enterText(
        find.byKey(const Key('delete_password')),
        'yanlis123',
      );
      await tester.tap(find.byKey(const Key('delete_submit')));
      await tester.pumpAndSettle();
      expect(find.text('Şifre hatalı.'), findsOneWidget);
      expect(AuthStore.session.value, isNotNull);

      reply = (_) => http.Response('{}', 200);
      await tester.enterText(
        find.byKey(const Key('delete_password')),
        'guclu1234',
      );
      await tester.tap(find.byKey(const Key('delete_submit')));
      await tester.pumpAndSettle();
    });

    expect(jsonDecode(deletes().last.body), {'password': 'guclu1234'});
    expect(AuthStore.session.value, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Google/Apple account: deletes with an e-mailed code', (
    tester,
  ) async {
    AuthStore.session.value = const AuthSession(
      accessToken: 'test-token',
      user: AuthUser(
        id: 8,
        email: 'ayse@gmail.com',
        fullName: 'Ayşe Yılmaz',
        emailVerified: true,
        hasPassword: false,
      ),
    );
    await withServer(() async {
      await openDeleteSheet(tester);
      expect(find.byKey(const Key('delete_password')), findsNothing);
      expect(find.byKey(const Key('delete_submit')), findsNothing);

      await tester.tap(find.byKey(const Key('delete_send_code')));
      await tester.pumpAndSettle();
      expect(
        requests.single.url.path,
        '/auth/account-deletion/request',
      );
      expect(find.text(trL10n.settingsDeleteCodeSent), findsOneWidget);

      await tester.enterText(find.byKey(const Key('delete_code')), '123456');
      await tester.tap(find.byKey(const Key('delete_submit')));
      await tester.pump(const Duration(minutes: 2));
      await tester.pumpAndSettle();
    });

    expect(jsonDecode(deletes().single.body), {'code': '123456'});
    expect(AuthStore.session.value, isNull);
  });

  test('a session saved before has_password existed reads as true', () {
    final user = AuthUser.fromJson({'id': 1, 'email': 'a@b.co'});
    expect(user.hasPassword, isTrue);
    expect(AuthUser.fromJson(user.toJson()).hasPassword, isTrue);
    expect(
      AuthUser.fromJson({'id': 1, 'has_password': false}).hasPassword,
      isFalse,
    );
  });
}
