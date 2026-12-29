import 'package:fareshare_mobile/data/fare_api.dart';
import 'package:fareshare_mobile/data/models.dart';
import 'package:fareshare_mobile/ui/group_detail_page.dart';
import 'package:fareshare_mobile/ui/group_forms.dart';
import 'package:fareshare_mobile/ui/common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

const aliceId = '80000000-0000-0000-0000-000000000001';
const bobId = '70000000-0000-0000-0000-000000000002';
const groupId = '10000000-0000-0000-0000-000000000003';

final testGroup = FareGroup.fromJson({
  'id': groupId,
  'name': 'Trip',
  'currencyCode': 'INR',
  'members': [
    {'userId': aliceId, 'displayName': 'Alice', 'email': 'alice@example.com'},
    {'userId': bobId, 'displayName': 'Bob', 'email': 'bob@example.com'},
  ],
});

class FakeFareApi extends FareApi {
  FakeFareApi({this.myBalance = 45000})
      : super(baseUrl: 'http://unused', devEmail: 'alice@example.com');

  final int myBalance;

  Map<String, dynamic>? createdExpense;
  String? createdKey;

  @override
  Future<FareGroup> group(String id) async => testGroup;

  @override
  Future<List<Expense>> expenses(String id) async => [
        Expense.fromJson({
          'id': '20000000-0000-0000-0000-000000000004',
          'groupId': groupId,
          'payerId': aliceId,
          'creatorId': aliceId,
          'description': 'Dinner',
          'amountMinor': 90000,
          'spentOn': '2026-11-01',
          'shares': [
            {'userId': aliceId, 'amountMinor': 45000},
            {'userId': bobId, 'amountMinor': 45000},
          ],
          'reversed': false,
          'version': 0,
          'createdAt': '2026-11-01T12:00:00Z',
        }),
      ];

  @override
  Future<BalanceSummary> balances(String id) async => BalanceSummary.fromJson({
        'groupId': groupId,
        'currencyCode': 'INR',
        'balances': {aliceId: myBalance, bobId: -myBalance},
        'suggestedPayments': [
          {'fromUserId': bobId, 'toUserId': aliceId, 'amountMinor': 45000},
        ],
      });

  @override
  Future<List<Settlement>> settlements(String id) async => [];

  @override
  Future<List<Activity>> activity(String id) async => [];

  @override
  Future<Expense> createExpense(
      String groupId, Map<String, dynamic> body, String key) async {
    createdExpense = body;
    createdKey = key;
    return (await expenses(groupId)).first;
  }
}

void main() {
  test('expense request keys are generated for web and mobile', () {
    final keys = List.generate(100, (_) => newRequestKey());
    expect(keys.toSet(), hasLength(100));
    for (final key in keys) {
      expect(key, matches(RegExp(r'^[0-9a-f]{32}$')));
    }
  });

  setUpAll(() async {
    Intl.defaultLocale = 'en_US';
    await initializeDateFormatting('en_US');
  });

  testWidgets('group detail shows ledger and creator actions', (tester) async {
    final api = FakeFareApi();
    await tester.pumpWidget(MaterialApp(
      home: GroupDetailPage(
        api: api,
        initialGroup: testGroup,
        me: testGroup.members.first,
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Dinner'), findsOneWidget);
    expect(find.text('INR 900.00'), findsOneWidget);
    await tester.tap(find.text('Dinner'));
    await tester.pumpAndSettle();
    expect(find.text('Edit'), findsOneWidget);
    expect(find.text('Reverse'), findsOneWidget);

    await tester.tap(find.text('Balances'));
    await tester.pumpAndSettle();
    expect(find.text('You are owed'), findsOneWidget);
    expect(
      tester.widget<Text>(find.text('You are owed')).style?.color,
      BalanceColors.owedToYou,
    );
    api.close();
  });

  testWidgets('money owed by the user has a distinct red balance card',
      (tester) async {
    final api = FakeFareApi(myBalance: -45000);
    await tester.pumpWidget(MaterialApp(
      home: GroupDetailPage(
        api: api,
        initialGroup: testGroup,
        me: testGroup.members.first,
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Balances'));
    await tester.pumpAndSettle();

    expect(find.text('You owe'), findsOneWidget);
    expect(
      tester.widget<Text>(find.text('You owe')).style?.color,
      BalanceColors.youOwe,
    );
    expect(
      tester
          .widget<Card>(
            find
                .ancestor(of: find.text('You owe'), matching: find.byType(Card))
                .first,
          )
          .color,
      BalanceColors.youOweBackground,
    );
    expect(
      tester.widget<Text>(find.text('Owes')).style?.color,
      BalanceColors.youOwe,
    );
    api.close();
  });

  testWidgets('equal split preview matches backend remainder order',
      (tester) async {
    final api = FakeFareApi();
    await tester.pumpWidget(MaterialApp(
      home: ExpenseFormPage(
        api: api,
        group: testGroup,
        me: testGroup.members.first,
      ),
    ));

    await tester.enterText(
        find.widgetWithText(TextField, 'What was it for?'), 'Tea');
    await tester.enterText(
        find.widgetWithText(TextField, 'Amount (INR)'), '0.01');
    tester.testTextInput.hide();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Review split'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Review split'));
    await tester.pumpAndSettle();

    expect(find.text('INR 0.01'), findsOneWidget);
    expect(find.text('INR 0.00'), findsOneWidget);
    await tester.tap(find.text('Save expense'));
    await tester.pumpAndSettle();

    expect(api.createdExpense?['splitMethod'], 'EQUAL');
    expect(api.createdExpense?['amountMinor'], 1);
    expect(api.createdKey, isNotEmpty);
    api.close();
  });
}
