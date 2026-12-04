import 'dart:convert';

import 'package:flutter_application_1/core/services/state_sync.dart';
import 'package:flutter_application_1/core/state/auth_store.dart';
import 'package:flutter_application_1/core/state/user_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    signInForTest();
    StateSync.enabled = true;
  });
  tearDown(() {
    StateSync.enabled = false;
    AuthStore.session.value = null;
  });

  http.Response json(Object body) => http.Response(
    jsonEncode(body),
    200,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );

  test('a newer copy on the account replaces the one on this phone', () async {
    await http.runWithClient(
      () async {
        await UserStorage.writeJson('body', {'heightCm': 160}, updatedAt: 1000);
        await StateSync.pull();
      },
      () => MockClient((request) async {
        expect(request.headers['Authorization'], 'Bearer test-token');
        return json({
          'body': {
            'data': {'heightCm': 172},
            'updated_at': 2000,
          },
        });
      }),
    );
    expect(await UserStorage.readJson('body'), {'heightCm': 172});
    expect(await UserStorage.updatedAt('body'), 2000);
  });

  test('a newer copy on this phone is sent to the account', () async {
    final puts = <String, Object?>{};
    await http.runWithClient(
      () async {
        await UserStorage.writeJson('favorites', ['squat'], updatedAt: 5000);
        await StateSync.pull();
        await Future<void>.delayed(Duration.zero);
      },
      () => MockClient((request) async {
        if (request.method == 'PUT') {
          puts[request.url.path] = jsonDecode(request.body);
          return json({});
        }
        return json({
          'favorites': {'data': <String>[], 'updated_at': 100},
        });
      }),
    );
    expect(puts['/me/state/favorites'], {
      'data': ['squat'],
      'updated_at': 5000,
    });
    // The older server copy did not overwrite it.
    expect(await UserStorage.readJson('favorites'), ['squat']);
  });

  test('a local change is sent right away; local-only data is not', () async {
    final sent = <String>[];
    await http.runWithClient(
      () async {
        await UserStorage.writeJson('program.v2', {'level': 'advanced'});
        await UserStorage.writeJson('not.synced', {'x': 1});
        await Future<void>.delayed(Duration.zero);
      },
      () => MockClient((request) async {
        sent.add('${request.method} ${request.url.path}');
        return json({});
      }),
    );
    expect(sent, ['PUT /me/state/program.v2']);
  });
}
