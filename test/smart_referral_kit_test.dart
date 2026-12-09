import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_referral_kit/smart_referral_kit.dart';

void main() {
  group('InviteCode', () {
    test('generate produces a valid9-char code on the Crockford alphabet', () {
      final code = InviteCode.generate(random: Random(42));
      expect(code.value, hasLength(9));
      expect(code.isValid, isTrue);
      for (final ch in code.value.split('')) {
        expect(InviteCode.checksumAlphabet.contains(ch), isTrue);
      }
      for (final ch in code.value.substring(0, 8).split('')) {
        expect(InviteCode.alphabet.contains(ch), isTrue);
      }
    });

    test('tryParse round-trips generate() and normalizes presentation', () {
      final code = InviteCode.generate(random: Random(7));
      final round = InviteCode.tryParse(code.value);
      expect(round, isNotNull);
      expect(round!.value, code.value);

      final messy =
          ' ${code.value.substring(0, 4).toLowerCase()}-'
          '${code.value.substring(4, 8).toLowerCase()}-'
          '${code.value[8].toLowerCase()} ';
      final normalized = InviteCode.tryParse(messy);
      expect(normalized, isNotNull);
      expect(normalized!.value, code.value);
    });

    test('tryParse rejects bad checksum, bad length and excluded letters', () {
      expect(InviteCode.tryParse('ABCDEFGHA'), isNotNull); // known-good
      expect(InviteCode.tryParse('ABCDEFGHB'), isNull); // wrong checksum
      expect(InviteCode.tryParse('ABCD-EFGH'), isNull); // missing checksum
      expect(InviteCode.tryParse('ABCD-EFGI-A'), isNull); // 'I' excluded
      expect(InviteCode.tryParse(''), isNull);
      expect(InviteCode.tryParse('not a code!'), isNull);
    });
  });

  group('InviteLinkParser', () {
    final valid = InviteCode.generate(random: Random(1)).value;

    test('parses every supported link form', () {
      final table = <String, String>{
        'myapp://invite/$valid': InviteLinkParser.sourceScheme,
        'https://example.com/invite/$valid': InviteLinkParser.sourcePath,
        'https://example.com/invite/$valid/': InviteLinkParser.sourcePath,
        'https://example.com/?invite=$valid': InviteLinkParser.sourceQuery,
        'https://example.com/app?ref=x&invite=$valid':
            InviteLinkParser.sourceQuery,
        valid: InviteLinkParser.sourceBare,
        '${valid.substring(0, 4).toLowerCase()}-'
            '${valid.substring(4).toLowerCase()}': InviteLinkParser.sourceBare,
      };
      for (final entry in table.entries) {
        final parsed = InviteLinkParser.parse(entry.key);
        expect(parsed, isNotNull, reason: entry.key);
        expect(parsed!.code, valid, reason: entry.key);
        expect(parsed.source, entry.value, reason: entry.key);
      }
    });

    test('returns null for non-invite and invalid inputs', () {
      final negatives = <String>[
        '',
        '    ',
        'hello world',
        'https://example.com/about',
        'https://example.com/invite/ABCDEFGHB', // bad checksum
        'myapp://invite/SHORT', // too short
        'https://example.com/?ref=$valid', // wrong query param
      ];
      for (final raw in negatives) {
        expect(InviteLinkParser.parse(raw), isNull, reason: raw);
      }
    });
  });

  group('buildInviteLink', () {
    const code = 'ABCDEFGHA';

    test('uses the path form for a plain base', () {
      expect(
        buildInviteLink(code, base: 'https://example.com'),
        'https://example.com/invite/ABCDEFGHA',
      );
      expect(
        buildInviteLink(code, base: 'https://example.com/'),
        'https://example.com/invite/ABCDEFGHA',
      );
    });

    test('joins an existing query with the invite param', () {
      expect(
        buildInviteLink(code, base: 'https://example.com/app?lang=en'),
        'https://example.com/app?lang=en&invite=ABCDEFGHA',
      );
    });
  });

  group('ReferralStore', () {
    TestWidgetsFlutterBinding.ensureInitialized();

    test('ensure → record → pending → converted flow', () async {
      SharedPreferences.setMockInitialValues({});
      final store = ReferralStore();

      final mine = await store.ensureMyCode();
      expect(InviteCode.tryParse(mine), isNotNull);
      expect(await store.ensureMyCode(), mine, reason: 'stable across calls');
      expect(await store.status, ReferralStatus.none);
      expect(await store.inviterCode, isNull);

      await store.recordInviter('ABCDEFGHA', source: 'link');
      expect(await store.inviterCode, 'ABCDEFGHA');
      expect(await store.status, ReferralStatus.pending);

      await store.markConverted();
      expect(await store.status, ReferralStatus.converted);

      // Never downgrades a converted store.
      await store.recordInviter('ABCDEFGHA');
      expect(await store.status, ReferralStatus.converted);
    });

    test('storageKey scopes stores independently', () async {
      SharedPreferences.setMockInitialValues({});
      final a = ReferralStore();
      await a.ensureMyCode();
      await a.recordInviter('ABCDEFGHA');

      final b = ReferralStore(storageKey: 'other');
      expect(await b.inviterCode, isNull);
      expect(await b.status, ReferralStatus.none);
    });

    test('recordInviter rejects invalid codes', () async {
      SharedPreferences.setMockInitialValues({});
      final store = ReferralStore();
      expect(store.recordInviter('nope'), throwsA(isA<ArgumentError>()));
    });
  });

  group('InviteCodeField', () {
    testWidgets('shows a validation error and does not submit invalid input',
        (tester) async {
      InviteCode? submitted;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: InviteCodeField(onSubmit: (c) => submitted = c),
        ),
      ));
      await tester.enterText(find.byType(TextFormField), 'ABCDEFGHB');
      await tester.pump();
      expect(find.text('Enter a valid invite code'), findsOneWidget);

      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(submitted, isNull);
    });

    testWidgets('submits a valid code via onSubmit', (tester) async {
      InviteCode? submitted;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: InviteCodeField(onSubmit: (c) => submitted = c),
        ),
      ));
      await tester.enterText(find.byType(TextFormField), 'ABCDEFGHA');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(submitted, isNotNull);
      expect(submitted!.value, 'ABCDEFGHA');
    });
  });

  group('ReferralStatusCard', () {
    Future<void> pumpCard(
      WidgetTester tester,
      ReferralStatus status, [
      String? inviter,
    ]) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: ReferralStatusCard(status: status, inviterCode: inviter),
        ),
      ));
    }

    testWidgets('shows the label for each status', (tester) async {
      const labels = {
        ReferralStatus.none: 'No referral yet',
        ReferralStatus.pending: 'Referral pending',
        ReferralStatus.converted: 'Referral converted',
      };
      for (final entry in labels.entries) {
        await pumpCard(tester, entry.key);
        expect(find.text(entry.value), findsOneWidget, reason: '${entry.key}');
      }
    });

    testWidgets('shows the inviter code when provided', (tester) async {
      await pumpCard(tester, ReferralStatus.pending, 'ABCDEFGHA');
      expect(find.text('Invited by ABCDEFGHA'), findsOneWidget);
    });
  });
}
