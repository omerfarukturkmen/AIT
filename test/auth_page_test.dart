import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_1/core/state/app_settings_store.dart';
import 'package:flutter_application_1/core/services/social_sign_in.dart';
import 'package:flutter_application_1/core/state/auth_store.dart';
import 'package:flutter_application_1/features/auth/auth_page.dart';
import 'package:flutter_application_1/features/auth/verify_email_sheet.dart';
import 'package:flutter_application_1/features/auth/widgets/auth_feedback.dart';
import 'package:flutter_application_1/models/auth_session_model.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

Map<String, dynamic> _sessionJson(String fullName) => {
  'access_token': 'test-token',
  'token_type': 'bearer',
  'user': {'id': 1, 'email': 'ayse@example.com', 'full_name': fullName},
};

Future<void> _pumpAuthPage(
  WidgetTester tester, {
  Size size = const Size(420, 1100),
  bool dark = false,
  WidgetBuilder? homeBuilder,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    wrapApp(
      AuthPage(homeBuilder: homeBuilder),
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    AuthStore.session.value = null;
  });

  testWidgets('login shows validation errors for empty fields', (tester) async {
    await _pumpAuthPage(tester);

    expect(find.text('Tekrar hoş geldin'), findsOneWidget);
    // Google/Apple are hidden until set up (see the test further below).
    expect(find.text('Google ile devam et'), findsNothing);
    expect(find.text('veya'), findsNothing);

    await _tapVisible(tester, find.byKey(const Key('login_submit')));

    expect(find.text('E-posta adresi gerekli.'), findsOneWidget);
    expect(find.text('Şifre gerekli.'), findsOneWidget);
  });

  testWidgets('password visibility toggle works', (tester) async {
    await _pumpAuthPage(tester);

    EditableText passwordField() => tester.widget<EditableText>(
      find.descendant(
        of: find.byKey(const Key('login_password')),
        matching: find.byType(EditableText),
      ),
    );

    expect(passwordField().obscureText, isTrue);
    await tester.tap(find.byTooltip('Şifreyi göster'));
    await tester.pump();
    expect(passwordField().obscureText, isFalse);
    await tester.tap(find.byTooltip('Şifreyi gizle'));
    await tester.pump();
    expect(passwordField().obscureText, isTrue);
  });

  testWidgets('switches between login and register', (tester) async {
    await _pumpAuthPage(tester);

    await _tapVisible(tester, find.text('Kayıt ol'));
    expect(find.text('Hesabını oluştur'), findsOneWidget);
    // Google/Apple are hidden until set up (see the test further below).
    expect(find.text('Google ile kayıt ol'), findsNothing);

    await _tapVisible(tester, find.text('Giriş yap'));
    expect(find.text('Tekrar hoş geldin'), findsOneWidget);
  });

  testWidgets('register validates passwords, match and terms', (tester) async {
    await _pumpAuthPage(tester);
    await _tapVisible(tester, find.text('Kayıt ol'));

    await tester.enterText(
      find.byKey(const Key('register_name')),
      'Ayşe Yılmaz',
    );
    await tester.enterText(
      find.byKey(const Key('register_email')),
      'ayse@example',
    );
    await tester.enterText(find.byKey(const Key('register_password')), 'kisa');
    await tester.enterText(find.byKey(const Key('register_confirm')), 'farkli');
    await _tapVisible(tester, find.byKey(const Key('register_submit')));

    expect(find.textContaining('Geçerli bir e-posta'), findsOneWidget);
    expect(find.text('Şifre en az 8 karakter olmalı.'), findsOneWidget);
    expect(find.text('Şifreler eşleşmiyor.'), findsOneWidget);
    expect(
      find.text('Devam etmek için koşulları kabul etmelisin.'),
      findsOneWidget,
    );
    expect(
      find.text('Analiz için videolarının işlenmesine onay vermelisin.'),
      findsOneWidget,
    );
  });

  // A button that only says "not available yet" gets an app rejected in
  // review, so providers that are not set up for this build are not shown.
  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    testWidgets('unconfigured social sign-in is hidden on ${platform.name}', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = platform;
      expect(SocialSignIn.offered, isEmpty);
      await _pumpAuthPage(tester);
      expect(find.text('Google ile devam et'), findsNothing);
      expect(find.text('Apple ile devam et'), findsNothing);
      expect(find.byType(AuthOrDivider), findsNothing);
      expect(find.byKey(const Key('login_submit')), findsOneWidget);

      await _tapVisible(tester, find.text('Kayıt ol'));
      expect(find.byKey(const Key('register_submit')), findsOneWidget);
      expect(find.text('Google ile kayıt ol'), findsNothing);
      expect(find.byType(AuthOrDivider), findsNothing);
      debugDefaultTargetPlatformOverride = null;
    });
  }

  testWidgets('login shows server error message', (tester) async {
    await http.runWithClient(
      () async {
        await _pumpAuthPage(tester);

        await tester.enterText(
          find.byKey(const Key('login_email')),
          'ayse@example.com',
        );
        await tester.enterText(
          find.byKey(const Key('login_password')),
          'yanlis1234',
        );
        await _tapVisible(tester, find.byKey(const Key('login_submit')));

        expect(find.text('E-posta veya şifre hatalı.'), findsOneWidget);
        expect(AuthStore.session.value, isNull);
      },
      () => MockClient((request) async {
        return http.Response(
          jsonEncode({'detail': 'E-posta veya şifre hatalı.'}),
          401,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );
  });

  testWidgets('successful register stores session and opens the app', (
    tester,
  ) async {
    late Map<String, dynamic> sentBody;

    await http.runWithClient(
      () async {
        await _pumpAuthPage(
          tester,
          homeBuilder: (_) => const Scaffold(body: Text('home')),
        );
        await _tapVisible(tester, find.text('Kayıt ol'));

        await tester.enterText(
          find.byKey(const Key('register_name')),
          'Ayşe Yılmaz',
        );
        await tester.enterText(
          find.byKey(const Key('register_email')),
          'ayse@example.com',
        );
        await tester.enterText(
          find.byKey(const Key('register_password')),
          'guclu1234',
        );
        await tester.enterText(
          find.byKey(const Key('register_confirm')),
          'guclu1234',
        );
        await _tapVisible(tester, find.byKey(const Key('register_terms')));
        await _tapVisible(tester, find.byKey(const Key('register_consent')));
        await tester.ensureVisible(find.byKey(const Key('register_submit')));
        await tester.tap(find.byKey(const Key('register_submit')));
        // Let the request complete without settling MainNavigationPage's
        // ongoing animations.
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
      },
      () => MockClient((request) async {
        if (request.url.path == '/analyses') {
          return http.Response('{"analyses": []}', 200);
        }
        sentBody = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode(_sessionJson('Ayşe Yılmaz')),
          201,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );

    expect(sentBody['email'], 'ayse@example.com');
    expect(sentBody['full_name'], 'Ayşe Yılmaz');
    expect(AuthStore.session.value?.user.fullName, 'Ayşe Yılmaz');
    expect(find.text('home'), findsOneWidget);
    expect(find.textContaining('Hesabın oluşturuldu'), findsOneWidget);
  });

  for (final (name, size, dark) in [
    ('phone', const Size(360, 780), false),
    ('tablet', const Size(820, 1180), true),
    ('desktop', const Size(1440, 900), false),
  ]) {
    testWidgets('lays out without overflow on $name', (tester) async {
      await _pumpAuthPage(tester, size: size, dark: dark);
      expect(tester.takeException(), isNull);

      await _tapVisible(tester, find.text('Kayıt ol'));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('language button switches back and forth', (tester) async {
    AppSettingsStore.settings.value = AppSettingsStore.settings.value.copyWith(
      languageCode: 'tr',
    );
    await _pumpAuthPage(tester);
    final button = find.byKey(const Key('language_button'));

    expect(
      find.descendant(of: button, matching: find.text('EN')),
      findsOneWidget,
    );
    await _tapVisible(tester, button);
    expect(AppSettingsStore.settings.value.languageCode, 'en');
    expect(
      find.descendant(of: button, matching: find.text('TR')),
      findsOneWidget,
    );

    // The second tap used to set English again.
    await _tapVisible(tester, button);
    expect(AppSettingsStore.settings.value.languageCode, 'tr');
    expect(
      find.descendant(of: button, matching: find.text('EN')),
      findsOneWidget,
    );
  });

  testWidgets('code screen asks for a code only if none is still valid', (
    tester,
  ) async {
    AuthStore.session.value = AuthSession.fromJson(_sessionJson('Ayşe'));
    final requests = <Uri>[];

    await http.runWithClient(
      () async {
        await tester.pumpWidget(
          wrapApp(const Scaffold(body: VerifyEmailSheet())),
        );
        for (var i = 0; i < 5; i++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
      },
      () => MockClient((request) async {
        requests.add(request.url);
        return http.Response(
          jsonEncode({'message': 'ok', 'sent': true}),
          202,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }),
    );

    expect(requests, hasLength(1));
    expect(requests.single.path, '/auth/email-verification/request');
    expect(requests.single.queryParameters['if_missing'], 'true');
    expect(find.text('Yeni kod e-posta adresine gönderildi.'), findsOneWidget);
    expect(find.text('123456'), findsNothing);
  });

  testWidgets('sign-up links the KVKK notice and asks consent separately', (
    tester,
  ) async {
    await _pumpAuthPage(tester);
    await _tapVisible(tester, find.text('Kayıt ol'));
    await tester.ensureVisible(find.byKey(const Key('register_consent')));
    await tester.pumpAndSettle();
    // The notice only informs: a linked sentence, not a checkbox.
    expect(
      find.textContaining(
        "KVKK Aydınlatma Metni'nde anlatılıyor.",
        findRichText: true,
      ),
      findsOneWidget,
    );
    // Consent refers to the separate explicit consent text.
    expect(
      find.textContaining(
        "Açık Rıza Metni'ni okudum ve açık rıza veriyorum.",
        findRichText: true,
      ),
      findsOneWidget,
    );
  });
}
