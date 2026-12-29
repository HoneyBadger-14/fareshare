import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'models.dart';

class ApiFailure implements Exception {
  ApiFailure(this.message, {this.status});
  final String message;
  final int? status;

  @override
  String toString() => message;
}

class FareApi {
  FareApi({required this.baseUrl, required this.devEmail, http.Client? client})
      : _client = client ?? http.Client();

  final String baseUrl;
  final String devEmail;
  final http.Client _client;

  void close() => _client.close();

  Future<dynamic> _send(String method, String path,
      {Map<String, dynamic>? body, String? idempotencyKey}) async {
    try {
      final request = http.Request(method, Uri.parse('$baseUrl/api/v1$path'));
      request.headers['X-Dev-Email'] = devEmail;
      request.headers['Accept'] = 'application/json';
      if (idempotencyKey != null) {
        request.headers['Idempotency-Key'] = idempotencyKey;
      }
      if (body != null) {
        request.headers['Content-Type'] = 'application/json';
        request.body = jsonEncode(body);
      }
      final streamed =
          await _client.send(request).timeout(const Duration(seconds: 20));
      final response = await http.Response.fromStream(streamed)
          .timeout(const Duration(seconds: 20));
      final text = response.body;
      final decoded = text.isEmpty ? null : jsonDecode(text);
      if (response.statusCode >= 400) {
        final error = decoded is Map ? decoded['error']?.toString() : null;
        throw ApiFailure(error ?? 'Request failed',
            status: response.statusCode);
      }
      return decoded;
    } on ApiFailure {
      rethrow;
    } on http.ClientException {
      throw ApiFailure(
          'Cannot reach the API. Check Spring Boot, the API address, and browser CORS settings.');
    } on TimeoutException {
      throw ApiFailure('Request timed out. Check the API and try again.');
    } on FormatException {
      throw ApiFailure('The API returned an unexpected response.');
    } on Exception {
      throw ApiFailure('Request timed out or the connection was interrupted.');
    }
  }

  Future<Member> me() async => Member.fromJson(await _send('GET', '/me'));
  Future<List<Country>> countries() async =>
      array(await _send('GET', '/catalog/countries'))
          .map(Country.fromJson)
          .toList();
  Future<List<FareGroup>> groups() async =>
      array(await _send('GET', '/groups')).map(FareGroup.fromJson).toList();
  Future<FareGroup> group(String id) async =>
      FareGroup.fromJson(await _send('GET', '/groups/$id'));
  Future<FareGroup> createGroup(String name, String currency) async =>
      FareGroup.fromJson(await _send('POST', '/groups',
          body: {'name': name, 'currencyCode': currency}));
  Future<Invite> invite(String groupId, String email) async => Invite.fromJson(
      await _send('POST', '/groups/$groupId/invites', body: {'email': email}));
  Future<FareGroup> acceptInvite(String token) async => FareGroup.fromJson(
      await _send('POST', '/invites/accept', body: {'token': token}));
  Future<List<Expense>> expenses(String groupId) async =>
      array(await _send('GET', '/groups/$groupId/expenses'))
          .map(Expense.fromJson)
          .toList();
  Future<Expense> createExpense(
          String groupId, Map<String, dynamic> body, String key) async =>
      Expense.fromJson(await _send('POST', '/groups/$groupId/expenses',
          body: body, idempotencyKey: key));
  Future<Expense> editExpense(
          String groupId, String id, Map<String, dynamic> body) async =>
      Expense.fromJson(
          await _send('PATCH', '/groups/$groupId/expenses/$id', body: body));
  Future<Expense> reverseExpense(String groupId, String id) async =>
      Expense.fromJson(
          await _send('POST', '/groups/$groupId/expenses/$id/reverse'));
  Future<BalanceSummary> balances(String groupId) async =>
      BalanceSummary.fromJson(await _send('GET', '/groups/$groupId/balances'));
  Future<List<Settlement>> settlements(String groupId) async =>
      array(await _send('GET', '/groups/$groupId/settlements'))
          .map(Settlement.fromJson)
          .toList();
  Future<Settlement> createSettlement(
          String groupId, Map<String, dynamic> body, String key) async =>
      Settlement.fromJson(await _send('POST', '/groups/$groupId/settlements',
          body: body, idempotencyKey: key));
  Future<Settlement> decideSettlement(String id, bool confirm) async =>
      Settlement.fromJson(await _send(
          'POST', '/settlements/$id/${confirm ? 'confirm' : 'reject'}'));
  Future<List<Activity>> activity(String groupId) async =>
      array(await _send('GET', '/groups/$groupId/activity'))
          .map(Activity.fromJson)
          .toList();
}
