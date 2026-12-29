import 'dart:convert';

import 'package:fareshare_mobile/data/fare_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('local API client sends dev identity and idempotency key', () async {
    final client = MockClient((request) async {
      expect(request.url.toString(),
          'http://127.0.0.1:8080/api/v1/groups/group-1/expenses');
      expect(request.headers['X-Dev-Email'], 'alice@example.com');
      expect(request.headers['Idempotency-Key'], 'request-1');
      expect(jsonDecode(request.body)['amountMinor'], 100);
      return http.Response(
          jsonEncode({
            'id': 'expense-1',
            'groupId': 'group-1',
            'payerId': 'alice-1',
            'creatorId': 'alice-1',
            'description': 'Coffee',
            'amountMinor': 100,
            'spentOn': '2026-11-02',
            'shares': [
              {'userId': 'alice-1', 'amountMinor': 100},
            ],
            'reversed': false,
            'version': 0,
            'createdAt': '2026-11-02T00:00:00Z',
          }),
          201,
          headers: {'content-type': 'application/json'});
    });
    final api = FareApi(
      baseUrl: 'http://127.0.0.1:8080',
      devEmail: 'alice@example.com',
      client: client,
    );

    final expense = await api.createExpense(
        'group-1',
        {
          'description': 'Coffee',
          'amountMinor': 100,
        },
        'request-1');
    expect(expense.description, 'Coffee');
    api.close();
  });
}
