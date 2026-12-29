Map<String, dynamic> object(dynamic value) =>
    Map<String, dynamic>.from(value as Map);
List<dynamic> array(dynamic value) => List<dynamic>.from(value as List);

class Member {
  Member.fromJson(dynamic value)
      : id = object(value)['userId'] as String,
        name = object(value)['displayName'] as String,
        email = object(value)['email'] as String;

  final String id;
  final String name;
  final String email;
}

class Country {
  Country.fromJson(dynamic value)
      : code = object(value)['code'] as String,
        name = object(value)['name'] as String,
        currency = object(value)['defaultCurrencyCode'] as String;

  final String code;
  final String name;
  final String currency;
}

class FareGroup {
  FareGroup.fromJson(dynamic value)
      : id = object(value)['id'] as String,
        name = object(value)['name'] as String,
        currency = object(value)['currencyCode'] as String,
        members = array(object(value)['members']).map(Member.fromJson).toList();

  final String id;
  final String name;
  final String currency;
  final List<Member> members;

  String memberName(String id) {
    for (final member in members) {
      if (member.id == id) return member.name;
    }
    return 'Former member';
  }
}

class ExpenseShare {
  ExpenseShare.fromJson(dynamic value)
      : userId = object(value)['userId'] as String,
        amountMinor = (object(value)['amountMinor'] as num).toInt();

  final String userId;
  final int amountMinor;
}

class Expense {
  Expense.fromJson(dynamic value)
      : id = object(value)['id'] as String,
        payerId = object(value)['payerId'] as String,
        creatorId = object(value)['creatorId'] as String,
        description = object(value)['description'] as String,
        amountMinor = (object(value)['amountMinor'] as num).toInt(),
        spentOn = DateTime.parse(object(value)['spentOn'] as String),
        shares =
            array(object(value)['shares']).map(ExpenseShare.fromJson).toList(),
        reversed = object(value)['reversed'] as bool,
        version = (object(value)['version'] as num).toInt(),
        createdAt = DateTime.parse(object(value)['createdAt'] as String);

  final String id;
  final String payerId;
  final String creatorId;
  final String description;
  final int amountMinor;

  /// Calendar date from the API. Format with yyyy-MM-dd; do not call toLocal().
  final DateTime spentOn;
  final List<ExpenseShare> shares;
  final bool reversed;
  final int version;
  final DateTime createdAt;
}

class SuggestedPayment {
  SuggestedPayment.fromJson(dynamic value)
      : fromId = object(value)['fromUserId'] as String,
        toId = object(value)['toUserId'] as String,
        amountMinor = (object(value)['amountMinor'] as num).toInt();

  final String fromId;
  final String toId;
  final int amountMinor;
}

class BalanceSummary {
  BalanceSummary.fromJson(dynamic value)
      : balances = object(object(value)['balances']).map(
          (key, value) => MapEntry(key, (value as num).toInt()),
        ),
        suggestions = array(object(value)['suggestedPayments'])
            .map(SuggestedPayment.fromJson)
            .toList();

  final Map<String, int> balances;
  final List<SuggestedPayment> suggestions;
}

class Settlement {
  Settlement.fromJson(dynamic value)
      : id = object(value)['id'] as String,
        senderId = object(value)['senderId'] as String,
        recipientId = object(value)['recipientId'] as String,
        amountMinor = (object(value)['amountMinor'] as num).toInt(),
        status = object(value)['status'] as String,
        createdAt = DateTime.parse(object(value)['createdAt'] as String);

  final String id;
  final String senderId;
  final String recipientId;
  final int amountMinor;
  final String status;
  final DateTime createdAt;
}

class Activity {
  Activity.fromJson(dynamic value)
      : id = object(value)['id'] as String,
        actorId = object(value)['actorId'] as String,
        type = object(value)['eventType'] as String,
        createdAt = DateTime.parse(object(value)['createdAt'] as String);

  final String id;
  final String actorId;
  final String type;
  final DateTime createdAt;
}

class Invite {
  Invite.fromJson(dynamic value)
      : email = object(value)['invitedEmail'] as String,
        expiresAt = DateTime.parse(object(value)['expiresAt'] as String),
        localJoinLink = object(value)['localJoinLink'] as String?;

  final String email;
  final DateTime expiresAt;
  final String? localJoinLink;
}
