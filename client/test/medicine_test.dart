import 'dart:async';
import 'dart:convert';

import 'package:arogyavani/models/medicine_result.dart';
import 'package:arogyavani/providers/language_provider.dart';
import 'package:arogyavani/providers/medicine_provider.dart';
import 'package:arogyavani/providers/voice_provider.dart';
import 'package:arogyavani/screens/medicine_screen.dart';
import 'package:arogyavani/services/api_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:arogyavani/l10n/app_localizations.dart';
import 'package:arogyavani/l10n/app_localizations_en.dart';
import 'package:arogyavani/l10n/app_localizations_kn.dart';
import 'package:arogyavani/config/routes.dart';

Map<String, dynamic> result(String status) => {
  'identificationStatus': status,
  'identifiedMedicine': status == 'identified' ? 'Example tablet' : '',
  'medicineInfo':
      status == 'identified' ? {'strength': '10 mg'} : <String, dynamic>{},
  'disclaimer': 'Verify this result with a pharmacist.',
};

final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+j8l8AAAAASUVORK5CYII=',
);

http.Response ok(dynamic data) => http.Response(
  jsonEncode({'success': true, 'data': data}),
  200,
  headers: {'content-type': 'application/json'},
);

void main() {
  group('ApiService', () {
    test(
      'sends Firebase bearer token and multipart field named file',
      () async {
        http.BaseRequest? captured;
        final client = MockClient((request) async {
          captured = request;
          return ok(result('identified'));
        });
        final api = ApiService(
          client: client,
          tokenProvider: () async => 'firebase-id-token',
          baseUrl: 'https://api.test',
        );
        await api.identifyMedicine([1, 2, 3], 'pill.jpg');
        expect(captured, isA<http.Request>());
        final request = captured! as http.Request;
        expect(request.headers['Authorization'], 'Bearer firebase-id-token');
        expect(request.url.path, '/api/medicine/identify');
        expect(
          request.headers['Content-Type'],
          startsWith('multipart/form-data; boundary='),
        );
        expect(request.body, contains('name="file"; filename="pill.jpg"'));
        expect(request.body, contains('content-type: image/jpeg'));
        expect(request.body, contains('\r\n\r\n\u0001\u0002\u0003\r\n'));
      },
    );

    test(
      'loads history with Firebase bearer token and parses nullable image fields',
      () async {
        http.BaseRequest? captured;
        final api = ApiService(
          client: MockClient((request) async {
            captured = request;
            return ok([
              {
                'lookupId': 'lookup-1',
                'filePath': null,
                'imageUrl': null,
                'identificationStatus': 'uncertain',
                'identifiedMedicine': '',
                'medicineInfo': {},
                'disclaimer': 'Verify with a pharmacist.',
                'createdAt': '2026-01-01T00:00:00.000Z',
              },
              {
                'lookupId': 'lookup-2',
                'filePath':
                    'medicine-images/user-id/123e4567-e89b-42d3-a456-426614174000',
                'imageUrl': 'https://storage.test/signed-image',
                'identificationStatus': 'identified',
                'identifiedMedicine': 'Example tablet',
                'medicineInfo': {'strength': '10 mg'},
                'disclaimer': 'Verify with a pharmacist.',
                'createdAt': '2026-01-02T00:00:00.000Z',
              },
            ]);
          }),
          tokenProvider: () async => 'firebase-id-token',
          baseUrl: 'https://api.test',
        );
        final records = await api.getMedicineHistory();
        expect(captured!.url.path, '/api/medicine/history');
        expect(captured!.headers['Authorization'], 'Bearer firebase-id-token');
        expect(records.first.lookupId, 'lookup-1');
        expect(records.first.filePath, isNull);
        expect(records.first.imageUrl, isNull);
        expect(records[1].filePath, startsWith('medicine-images/'));
        expect(records[1].imageUrl, 'https://storage.test/signed-image');
      },
    );

    test('reports history API failure', () async {
      final api = ApiService(
        client: MockClient(
          (_) async => http.Response(
            jsonEncode({
              'success': false,
              'error': {
                'code': 'MEDICINE_HISTORY_FETCH_FAILED',
                'message': 'failed',
              },
            }),
            502,
          ),
        ),
        tokenProvider: () async => 'token',
      );
      await expectLater(api.getMedicineHistory(), throwsA(isA<ApiException>()));
    });

    test('rejects missing token and reports HTTP/API failures', () async {
      final noToken = ApiService(
        client: MockClient((_) async => ok(result('identified'))),
        tokenProvider: () async => null,
      );
      await expectLater(
        noToken.identifyMedicine([1], 'x.jpg'),
        throwsA(isA<ApiException>()),
      );
      final failed = ApiService(
        client: MockClient(
          (_) async => http.Response(
            jsonEncode({
              'success': false,
              'error': {'message': 'Service unavailable'},
            }),
            502,
          ),
        ),
        tokenProvider: () async => 'token',
      );
      await expectLater(
        failed.identifyMedicine([1], 'x.jpg'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            'Service unavailable',
          ),
        ),
      );
    });
  });

  test('history record accepts a null filePath', () {
    final record = MedicineHistoryRecord.fromJson({
      'lookupId': 'lookup-1',
      'filePath': null,
      'imageUrl': null,
      'identificationStatus': 'uncertain',
      'identifiedMedicine': '',
      'medicineInfo': {},
      'disclaimer': 'Verify with a pharmacist.',
      'createdAt': '2026-01-01T00:00:00.000Z',
    });
    expect(record.filePath, isNull);
  });

  test('history accepts empty names for uncertain and not_medicine', () {
    for (final status in ['uncertain', 'not_medicine']) {
      final record = MedicineHistoryRecord.fromJson({
        'lookupId': 'lookup-1',
        'filePath': null,
        'imageUrl': null,
        'identificationStatus': status,
        'identifiedMedicine': '',
        'medicineInfo': <String, dynamic>{},
        'disclaimer': 'Verify.',
        'createdAt': '2026-01-01T00:00:00Z',
      });

      expect(record.identificationStatus, status);
      expect(record.identifiedMedicine, '');
    }
  });

  test('medicine response accepts all backend identification statuses', () {
    for (final status in ['identified', 'uncertain', 'not_medicine']) {
      final parsed = MedicineResult.fromJson(result(status));
      expect(parsed.identificationStatus, status);
    }
  });

  test('medicine result rejects blank identified name and disclaimer', () {
    for (final invalid in [
      {...result('identified'), 'identifiedMedicine': ''},
      {...result('identified'), 'identifiedMedicine': '  \t'},
      {...result('identified'), 'disclaimer': ''},
      {...result('identified'), 'disclaimer': ' \n'},
    ]) {
      expect(() => MedicineResult.fromJson(invalid), throwsFormatException);
    }
  });

  test('history record rejects blank required strings and malformed info', () {
    final valid = {
      'lookupId': 'lookup-1', 'filePath': null, 'imageUrl': null,
      'identificationStatus': 'identified', 'identifiedMedicine': 'Tablet',
      'medicineInfo': <String, dynamic>{}, 'disclaimer': 'Verify.',
      'createdAt': '2026-01-01T00:00:00Z',
    };
    for (final invalid in [
      {...valid, 'lookupId': ''},
      {...valid, 'lookupId': '  '},
      {...valid, 'identifiedMedicine': '  '},
      {...valid, 'disclaimer': ''},
      {...valid, 'disclaimer': ' \t'},
      {...valid, 'medicineInfo': {'strength': Object()}},
      {...valid, 'medicineInfo': {1: 'invalid key'}},
    ]) {
      expect(() => MedicineHistoryRecord.fromJson(invalid), throwsFormatException);
    }
  });

  test('history record rejects invalid status, info, and timestamps safely', () {
    final valid = {
      'lookupId': 'lookup-1', 'filePath': null, 'imageUrl': null,
      'identificationStatus': 'identified', 'identifiedMedicine': 'Tablet',
      'medicineInfo': <String, dynamic>{}, 'disclaimer': 'Verify.',
      'createdAt': '2026-01-01T00:00:00Z',
    };
    for (final invalid in [
      {...valid, 'identificationStatus': 'unknown'},
      {...valid, 'medicineInfo': null},
      {...valid, 'createdAt': 'not-a-date'},
      {...valid, 'createdAt': null},
      {...valid, 'identifiedMedicine': 42},
    ]) {
      expect(() => MedicineHistoryRecord.fromJson(invalid), throwsFormatException);
    }
  });

  test(
    'provider refreshes history after a successful identification',
    () async {
      final api = _HistoryApi();
      final provider = MedicineProvider(apiService: api);
      await provider.identify(_png, 'medicine.jpg');
      expect(api.historyCalls, 1);
      expect(provider.history.single.lookupId, 'history-1');
    },
  );

  test('clearing for a newly selected image invalidates identification', () async {
    final api = _DeferredIdentificationApi();
    final provider = MedicineProvider(apiService: api);
    final identification = provider.identify(_png, 'first.jpg');
    expect(provider.isLoading, isTrue);

    provider.clear();
    expect(provider.isLoading, isFalse);
    api.response.complete(result('identified'));
    await identification;

    expect(provider.result, isNull);
    expect(provider.error, isNull);
    expect(provider.isLoading, isFalse);
    expect(api.historyCalls, 0);
  });

  test('only the newest concurrent identification updates state', () async {
    final api = _ConcurrentIdentificationApi();
    final provider = MedicineProvider(apiService: api);
    final first = provider.identify(_png, 'first.jpg');
    final second = provider.identify(_png, 'second.jpg');
    api.responses[1].complete(result('uncertain'));
    await second;
    api.responses[0].complete(result('identified'));
    await first;
    expect(provider.result?.identificationStatus, 'uncertain');
    expect(provider.isLoading, isFalse);
    expect(provider.error, isNull);
  });

  test('only the newest history response updates provider state', () async {
    final api = _DeferredHistoryApi();
    final provider = MedicineProvider(apiService: api);
    final olderRequest = provider.loadHistory();
    final newerRequest = provider.loadHistory();

    api.responses[1].complete([_historyRecord('newer')]);
    await newerRequest;
    api.responses[0].complete([_historyRecord('older')]);
    await olderRequest;

    expect(provider.history.single.lookupId, 'newer');
    expect(provider.historyErrorCode, isNull);
    expect(provider.isHistoryLoading, isFalse);
  });

  test('older failed history request does not clear a newer success', () async {
    final api = _DeferredHistoryApi();
    final provider = MedicineProvider(apiService: api);
    final olderRequest = provider.loadHistory();
    final newerRequest = provider.loadHistory();

    api.responses[1].complete([_historyRecord('newer')]);
    await newerRequest;
    api.responses[0].completeError(
      const ApiException('old request failed', code: 'service'),
    );
    await olderRequest;

    expect(provider.history.single.lookupId, 'newer');
    expect(provider.historyErrorCode, isNull);
    expect(provider.isHistoryLoading, isFalse);
  });

  test(
    'provider handles empty history and retries failed history loading',
    () async {
      final api = _HistoryApi()..failHistory = true;
      final provider = MedicineProvider(apiService: api);
      await provider.loadHistory();
      expect(provider.historyErrorCode, 'MEDICINE_HISTORY_FETCH_FAILED');
      api.failHistory = false;
      api.returnHistoryRecord = false;
      await provider.loadHistory();
      expect(provider.historyErrorCode, isNull);
      expect(provider.history, isEmpty);
    },
  );

  test('failed history refresh preserves saved entries and clears on retry', () async {
    final api = _HistoryApi();
    final provider = MedicineProvider(apiService: api);
    await provider.loadHistory();
    expect(provider.history, hasLength(1));

    api.failHistory = true;
    await provider.loadHistory();
    expect(provider.history, hasLength(1));
    expect(provider.historyErrorCode, 'MEDICINE_HISTORY_FETCH_FAILED');
    expect(provider.isHistoryLoading, isFalse);

    api.failHistory = false;
    api.returnHistoryRecord = false;
    await provider.loadHistory();
    expect(provider.history, isEmpty);
    expect(provider.historyErrorCode, isNull);
    expect(provider.isHistoryLoading, isFalse);
  });

  test('medicine strings are available in English and Kannada', () {
    for (final locale in [AppLocalizationsEn(), AppLocalizationsKn()]) {
      expect(locale.medicineDisclaimer, isNotEmpty);
      expect(locale.medicineHistory, isNotEmpty);
      expect(locale.historyEmpty, isNotEmpty);
      expect(locale.historyError, isNotEmpty);
      expect(locale.imageReadError, isNotEmpty);
      expect(locale.medicineErrorService, isNotEmpty);
      expect(locale.medicineErrorImage, isNotEmpty);
      expect(locale.medicineErrorUpload, isNotEmpty);
      expect(locale.readAloud, isNotEmpty);
    }
    expect(
      AppLocalizationsEn().medicineHistory,
      isNot(AppLocalizationsKn().medicineHistory),
    );
  });

  testWidgets('history renders empty state and can retry a failure', (
    tester,
  ) async {
    final api = _HistoryApi()..failHistory = true;
    final provider = MedicineProvider(apiService: api);
    await provider.loadHistory();
    await tester.pumpWidget(_app(provider, null));
    await tester.pumpAndSettle();
    expect(
      find.text('Medicine history could not be loaded. Please try again.'),
      findsOneWidget,
    );
    api.failHistory = false;
    api.returnHistoryRecord = false;
    await tester.tap(find.byKey(const Key('medicine-history-retry')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('history-empty')), findsOneWidget);
  });

  testWidgets('history records expand to saved details and readable time', (
    tester,
  ) async {
    final api = _HistoryApi();
    final provider = MedicineProvider(apiService: api);
    await provider.loadHistory();
    await tester.pumpWidget(_app(provider, null));
    await tester.pumpAndSettle();
    expect(find.textContaining('Jan 1, 2026'), findsOneWidget);
    final historyTile = find.byType(ExpansionTile).last;
    await tester.ensureVisible(historyTile);
    await tester.tap(find.text('Example tablet').last);
    await tester.pumpAndSettle();
    expect(find.text('Strength: 10 mg'), findsOneWidget);
    expect(find.text('Verify with pharmacist.'), findsOneWidget);
  });

  testWidgets('image read failure is localized and leaves screen retryable', (
    tester,
  ) async {
    final provider = MedicineProvider(
      apiService: _FakeApi(result('identified')),
    );
    final image = XFile.fromData(_png, name: 'medicine.jpg');
    await tester.pumpWidget(
      _app(
        provider,
        image,
        imageReader: (_) async => throw StateError('read failed'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byIcon(Icons.search_rounded),
      160,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byIcon(Icons.search_rounded));
    await tester.pumpAndSettle();
    expect(find.textContaining('Unable to read this image.'), findsOneWidget);
    expect(find.text('Identify Medicine'), findsOneWidget);
    expect(provider.isLoading, isFalse);
  });

  testWidgets('camera and gallery picker failures show localized feedback', (
    tester,
  ) async {
    final provider = MedicineProvider(
      apiService: _FakeApi(result('identified')),
    );
    await tester.pumpWidget(
      _app(
        provider,
        null,
        imagePicker: (_) async => throw PlatformException(
          code: 'picker_failed',
          message: 'platform detail must not be shown',
        ),
      ),
    );

    await tester.tap(find.text('Take Photo'));
    await tester.pumpAndSettle();
    expect(
      find.text('Could not open the camera or gallery. Please try again.'),
      findsOneWidget,
    );
    expect(find.textContaining('platform detail'), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Choose from Gallery'));
    await tester.pumpAndSettle();
    expect(
      find.text('Could not open the camera or gallery. Please try again.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'result read-aloud uses selected language and handles voice failure',
    (tester) async {
      final provider = MedicineProvider(
        apiService: _FakeApi(result('identified')),
      );
      await provider.identify(_png, 'medicine.jpg');
      final voice = _MockVoiceProvider();
      await tester.pumpWidget(_app(provider, null, voiceProvider: voice));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('medicine-read-aloud')));
      await tester.tap(find.byKey(const Key('medicine-read-aloud')));
      await tester.pumpAndSettle();
      expect(voice.spokenText, contains('Example tablet'));
      expect(voice.spokenText, contains('strength: 10 mg'));
      expect(
        voice.spokenText,
        contains(AppLocalizationsEn().medicineDisclaimer),
      );
      expect(voice.languageCode, 'kn');

      voice.fail = true;
      await tester.tap(find.byKey(const Key('medicine-read-aloud')));
      await tester.pumpAndSettle();
      expect(
        find.text('Audio playback is unavailable right now.'),
        findsOneWidget,
      );
    },
  );

  testWidgets('renders all identification outcomes and disclaimer', (
    tester,
  ) async {
    for (final status in ['identified', 'uncertain', 'not_medicine']) {
      final provider = MedicineProvider(apiService: _FakeApi(result(status)));
      await provider.identify(_png, 'medicine.jpg');
      await tester.pumpWidget(_app(provider, null));
      await tester.scrollUntilVisible(
        find.text(AppLocalizationsEn().medicineDisclaimer),
        160,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.text(AppLocalizationsEn().medicineDisclaimer),
        findsOneWidget,
      );
      if (status == 'identified') {
        expect(find.text('Example tablet'), findsOneWidget);
        expect(find.text('Strength: 10 mg'), findsOneWidget);
      } else if (status == 'uncertain') {
        expect(
          find.textContaining('Identification is inconclusive'),
          findsOneWidget,
        );
        expect(find.text('Example tablet'), findsNothing);
      } else {
        expect(
          find.textContaining('does not appear to show medicine'),
          findsOneWidget,
        );
      }
    }
  });

  testWidgets('shows API failure and retries successfully', (tester) async {
    final api = _RetryApi();
    final provider = MedicineProvider(apiService: api);
    final image = XFile.fromData(_png, name: 'medicine.jpg');
    await tester.pumpWidget(
      _app(provider, image, imageReader: (_) async => _png),
    );
    await tester.scrollUntilVisible(
      find.byIcon(Icons.search_rounded),
      160,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Identify Medicine'));
    await tester.pumpAndSettle();
    expect(api.calls, 1);
    await tester.scrollUntilVisible(
      find.text('Medicine identification failed. Please try again.'),
      160,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.text('Medicine identification failed. Please try again.'),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.byKey(const Key('medicine-identify-retry')),
      160,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const Key('medicine-identify-retry')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Example tablet'),
      160,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Example tablet'), findsOneWidget);
    expect(api.calls, 2);
  });

  testWidgets('existing dashboard navigation reaches medicine screen', (
    tester,
  ) async {
    final router = createAppRouter(
      authStateChanges: Stream<bool>.value(true),
      isAuthenticated: () => true,
    );
    addTearDown(router.dispose);
    router.go('/dashboard');
    await tester.pumpWidget(_routerApp(router));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Medicine Guide').first);
    await tester.pumpAndSettle();
    expect(find.byType(MedicineScreen), findsOneWidget);
    expect(find.text('Take Photo'), findsOneWidget);
    expect(find.text('Choose from Gallery'), findsOneWidget);
  });
}

Widget _app(
  MedicineProvider provider,
  XFile? image, {
  Future<List<int>> Function(XFile image)? imageReader,
  Future<XFile?> Function(ImageSource source)? imagePicker,
  _MockVoiceProvider? voiceProvider,
}) => MultiProvider(
  providers: [
    ChangeNotifierProvider<MedicineProvider>.value(value: provider),
    ChangeNotifierProvider(create: (_) => LanguageProvider()),
    ChangeNotifierProvider<VoiceProvider>.value(
      value: voiceProvider ?? _MockVoiceProvider(),
    ),
  ],
  child: MaterialApp(
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    home: MedicineScreen(
      initialImage: image,
      imageReader: imageReader,
      imagePicker: imagePicker,
    ),
  ),
);

Widget _routerApp(GoRouter router) => MultiProvider(
  providers: [
    ChangeNotifierProvider(
      create:
          (_) => MedicineProvider(apiService: _FakeApi(result('uncertain'))),
    ),
    ChangeNotifierProvider(create: (_) => LanguageProvider()),
    ChangeNotifierProvider(create: (_) => VoiceProvider()),
  ],
  child: MaterialApp.router(
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    routerConfig: router,
  ),
);

class _FakeApi extends ApiService {
  _FakeApi(this.payload);
  final Map<String, dynamic> payload;
  @override
  Future<Map<String, dynamic>> identifyMedicine(
    List<int> bytes,
    String filename,
  ) async => payload;
  @override
  Future<List<MedicineHistoryRecord>> getMedicineHistory() async => [];
}

class _RetryApi extends ApiService {
  int calls = 0;
  @override
  Future<Map<String, dynamic>> identifyMedicine(
    List<int> bytes,
    String filename,
  ) async {
    calls++;
    if (calls == 1) {
      throw const ApiException('The image could not be analyzed right now.');
    }
    return result('identified');
  }

  @override
  Future<List<MedicineHistoryRecord>> getMedicineHistory() async => [];
}

class _DeferredIdentificationApi extends ApiService {
  final response = Completer<Map<String, dynamic>>();
  int historyCalls = 0;

  @override
  Future<Map<String, dynamic>> identifyMedicine(
    List<int> bytes,
    String filename,
  ) => response.future;

  @override
  Future<List<MedicineHistoryRecord>> getMedicineHistory() async {
    historyCalls++;
    return [];
  }
}

class _ConcurrentIdentificationApi extends ApiService {
  final responses = <Completer<Map<String, dynamic>>>[];
  @override
  Future<Map<String, dynamic>> identifyMedicine(List<int> bytes, String filename) {
    final response = Completer<Map<String, dynamic>>();
    responses.add(response);
    return response.future;
  }
}

class _DeferredHistoryApi extends ApiService {
  final List<Completer<List<MedicineHistoryRecord>>> responses = [];

  @override
  Future<List<MedicineHistoryRecord>> getMedicineHistory() {
    final response = Completer<List<MedicineHistoryRecord>>();
    responses.add(response);
    return response.future;
  }
}

MedicineHistoryRecord _historyRecord(String lookupId) =>
    MedicineHistoryRecord.fromJson({
      'lookupId': lookupId,
      'filePath': null,
      'imageUrl': null,
      'identificationStatus': 'uncertain',
      'identifiedMedicine': '',
      'medicineInfo': {},
      'disclaimer': 'Verify with a pharmacist.',
      'createdAt': '2026-01-01T00:00:00.000Z',
    });

class _HistoryApi extends ApiService {
  int historyCalls = 0;
  bool failHistory = false;
  bool returnHistoryRecord = true;
  @override
  Future<Map<String, dynamic>> identifyMedicine(
    List<int> bytes,
    String filename,
  ) async => result('identified');
  @override
  Future<List<MedicineHistoryRecord>> getMedicineHistory() async {
    historyCalls++;
    if (failHistory) {
      throw const ApiException(
        'history error',
        code: 'MEDICINE_HISTORY_FETCH_FAILED',
      );
    }
    if (!returnHistoryRecord) return [];
    return [
      MedicineHistoryRecord.fromJson({
        'lookupId': 'history-1',
        'filePath': null,
        'imageUrl': null,
        'identificationStatus': 'identified',
        'identifiedMedicine': 'Example tablet',
        'medicineInfo': {'strength': '10 mg'},
        'disclaimer': 'Verify with pharmacist.',
        'createdAt': '2026-01-01T00:00:00.000Z',
      }),
    ];
  }
}

class _MockVoiceProvider extends VoiceProvider {
  String spokenText = '';
  String languageCode = '';
  bool fail = false;
  @override
  bool get isSpeaking => false;
  @override
  Future<void> speak(String text, {required String languageCode}) async {
    spokenText = text;
    this.languageCode = languageCode;
    if (fail) throw StateError('audio unavailable');
  }

  @override
  Future<void> stopSpeaking() async {}
}
