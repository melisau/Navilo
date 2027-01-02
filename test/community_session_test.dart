import 'package:flutter_test/flutter_test.dart';
import 'package:navilo/data/community_session.dart';

class MemoryStore implements RefreshTokenStore {
  String? token;
  bool broken = false;
  MemoryStore([this.token]);
  @override
  Future<String?> read() async => broken ? throw StateError('read') : token;
  @override
  Future<void> write(String value) async =>
      broken ? throw StateError('write') : token = value;
  @override
  Future<void> delete() async => token = null;
}

class FakeAuth {
  final calls = <String>[];
  Object? refreshError;
  var issued = 0;

  Future<dynamic> post(String path, Map<String, dynamic> body,
      {Map<String, String>? query}) async {
    final refreshing = query?['grant_type'] == 'refresh_token';
    calls.add(refreshing ? 'refresh ${body['refresh_token']}' : 'signup');
    if (refreshing && refreshError != null) throw refreshError!;
    issued++;
    return {
      'access_token': 'access$issued',
      'refresh_token': 'refresh$issued',
      'expires_in': 3600,
    };
  }
}

void main() {
  late MemoryStore store;
  late FakeAuth auth;
  late DateTime now;
  CommunitySession open() => CommunitySession(store, now: () => now);

  setUp(() {
    store = MemoryStore();
    auth = FakeAuth();
    now = DateTime(2027, 1, 2, 12);
  });

  test('signs up once, stores the token and reuses the session', () async {
    final session = open();
    expect(await session.accessToken(auth.post), 'access1');
    expect(await session.accessToken(auth.post), 'access1');
    expect(auth.calls, ['signup']);
    expect(store.token, 'refresh1');
  });

  test('a restart refreshes the stored token instead of signing up', () async {
    store.token = 'saved';
    expect(await open().accessToken(auth.post), 'access1');
    expect(auth.calls, ['refresh saved']);
    expect(store.token, 'refresh1');
  });

  test('refreshes after expiry and after a rejected access token', () async {
    final session = open();
    await session.accessToken(auth.post);
    now = now.add(const Duration(hours: 1));
    expect(await session.accessToken(auth.post), 'access2');
    session.expireAccessToken();
    expect(await session.accessToken(auth.post), 'access3');
    expect(auth.calls, ['signup', 'refresh refresh1', 'refresh refresh2']);
  });

  test('a refused refresh token opens a new session', () async {
    store.token = 'revoked';
    auth.refreshError = SubmissionHttpException(400);
    expect(await open().accessToken(auth.post), 'access1');
    expect(auth.calls, ['refresh revoked', 'signup']);
    expect(store.token, 'refresh1');
  });

  test('server and network errors keep the contributor', () async {
    store.token = 'saved';
    final session = open();
    for (final error in [SubmissionHttpException(503), Exception('offline')]) {
      auth.refreshError = error;
      await expectLater(session.accessToken(auth.post), throwsA(error));
    }
    expect(auth.calls, ['refresh saved', 'refresh saved']);
    expect(store.token, 'saved');
  });

  test('concurrent submissions share one sign-up', () async {
    final session = open();
    final tokens = await Future.wait(
        [session.accessToken(auth.post), session.accessToken(auth.post)]);
    expect(tokens, ['access1', 'access1']);
    expect(auth.calls, ['signup']);
  });

  test('unusable secure storage does not block submission', () async {
    store.broken = true;
    final session = open();
    expect(await session.accessToken(auth.post), 'access1');
    now = now.add(const Duration(hours: 2));
    expect(await session.accessToken(auth.post), 'access2');
    expect(auth.calls, ['signup', 'refresh refresh1']);
  });

  test('forget removes the identity from the device', () async {
    final session = open();
    await session.accessToken(auth.post);
    await session.forget();
    expect(store.token, isNull);
    await session.accessToken(auth.post);
    expect(auth.calls, ['signup', 'signup']);
  });
}
