import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_firebase_kit/smart_firebase_kit.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test(
      'FirebaseSafeBoot falls back cleanly when google-services.json is absent',
      () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final boot = await FirebaseSafeBoot.initialize();
    expect(boot.isReady, isFalse);
    expect(boot.offlineReason, isNotEmpty);
  });

  test('Guest sign-in links to permanent email preserving uid, then wipes all',
      () async {
    var deletedAccount = false;
    final mockHttp = MockClient((req) async {
      final path = req.url.path;
      if (path.endsWith('/accounts:signUp')) {
        return http.Response(
          jsonEncode({
            'localId': 'guest_uid_777',
            'idToken': 'guest_jwt',
            'refreshToken': 'guest_ref',
            'expiresIn': '3600',
          }),
          200,
        );
      }
      if (path.endsWith('/accounts:update')) {
        return http.Response(
          jsonEncode({
            'localId': 'guest_uid_777',
            'email': 'keshab@example.com',
            'idToken': 'linked_jwt',
            'refreshToken': 'linked_ref',
            'expiresIn': '3600',
          }),
          200,
        );
      }
      if (path.endsWith('/accounts:delete')) {
        deletedAccount = true;
        return http.Response('{}', 200);
      }
      return http.Response('{}', 200);
    });

    final auth = await SmartFirebaseAuthController.create(
      webApiKey: 'AIzaTestKey',
      httpClient: mockHttp,
    );
    final store = InMemoryFirestoreUserStore();

    expect(await auth.signInAsGuest(), isTrue);
    expect(auth.session!.uid, 'guest_uid_777');
    expect(auth.isAnonymousGuest, isTrue);

    await store.upsertDocuments(
      uid: auth.session!.uid,
      subcollection: 'sync_records',
      documentsById: {
        'tx_1': {'amount': 999, 'updatedAtUtc': '2026-11-28T00:00:00Z'},
      },
    );

    // Link guest account to permanent email -> exact same uid preserved!
    expect(
      await auth.linkGuestToEmail(
        email: 'keshab@example.com',
        password: 'password123',
      ),
      isTrue,
    );
    expect(auth.session!.uid, 'guest_uid_777');
    expect(auth.isAnonymousGuest, isFalse);

    final docs = await store.fetchDocuments(
      uid: 'guest_uid_777',
      subcollection: 'sync_records',
    );
    expect(docs['tx_1']!['amount'], 999);

    // Play Store compliant account + cloud data deletion
    await auth.deleteAccountAndCloudData(userStore: store);
    expect(deletedAccount, isTrue);
    expect(auth.isSignedIn, isFalse);
    final afterWipe = await store.fetchDocuments(
      uid: 'guest_uid_777',
      subcollection: 'sync_records',
    );
    expect(afterWipe, isEmpty);
  });

  testWidgets(
      'Bangla FirebaseAccountCard renders Safe-Boot offline & guest flow',
      (tester) async {
    final auth = await SmartFirebaseAuthController.create();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FirebaseAccountCard(
            controller: auth,
            strings: const FirebaseKitStrings.bn(),
          ),
        ),
      ),
    );

    expect(find.textContaining('নিরাপদে অফলাইন মোডে চলছে'), findsOneWidget);
    await tester.tap(find.text('সাইন ইন'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('গেস্ট হিসেবে চালান'));
    await tester.pumpAndSettle();
    expect(find.textContaining('গেস্ট অ্যাকাউন্ট'), findsOneWidget);
  });
}
