import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../data/fare_api.dart';
import '../data/models.dart';
import '../data/money.dart';
import 'common.dart';

String newRequestKey() {
  final random = Random.secure();
  return List.generate(
    16,
    (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
}

// Java's UUID.compareTo compares two signed 64-bit halves. This preserves the
// API's remainder assignment when an equal split has spare minor units.
int compareUuidLikeJava(String a, String b) {
  final left = a.replaceAll('-', '').toLowerCase();
  final right = b.replaceAll('-', '').toLowerCase();
  for (var start = 0; start < 32; start += 16) {
    final x = left.substring(start, start + 16);
    final y = right.substring(start, start + 16);
    final xNegative = int.parse(x[0], radix: 16) >= 8;
    final yNegative = int.parse(y[0], radix: 16) >= 8;
    if (xNegative != yNegative) return xNegative ? -1 : 1;
    final compared = x.compareTo(y);
    if (compared != 0) return compared;
  }
  return 0;
}

class InvitePage extends StatefulWidget {
  const InvitePage({super.key, required this.api, required this.group});
  final FareApi api;
  final FareGroup group;

  @override
  State<InvitePage> createState() => _InvitePageState();
}

class _InvitePageState extends State<InvitePage> {
  final _email = TextEditingController();
  Invite? _invite;
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final email = _email.text.trim();
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email)) {
      setState(() => _error = 'Enter a valid email address.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final invite = await widget.api.invite(widget.group.id, email);
      if (mounted) setState(() => _invite = invite);
    } catch (error) {
      if (mounted) setState(() => _error = friendlyError(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Invite member')),
        body: ListView(padding: const EdgeInsets.all(20), children: [
          Text(
              'Invite someone to ${widget.group.name}. They must accept while signed in with this email address.'),
          const SizedBox(height: 20),
          TextField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(labelText: 'Email address'),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
          const SizedBox(height: 20),
          FilledButton(
              onPressed: _saving ? null : _send,
              child: Text(_saving ? 'Creating…' : 'Create invitation')),
          if (_invite != null) ...[
            const SizedBox(height: 28),
            const Text('Invitation created',
                style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(
                'For ${_invite!.email} · expires ${eventTime(_invite!.expiresAt)}'),
            if (_invite!.localJoinLink != null) ...[
              const SizedBox(height: 12),
              const Text('Local test link (email delivery is not configured):'),
              SelectableText(_invite!.localJoinLink!),
              TextButton.icon(
                onPressed: () async {
                  await Clipboard.setData(
                      ClipboardData(text: _invite!.localJoinLink!));
                  if (context.mounted)
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Link copied')),
                    );
                },
                icon: const Icon(Icons.copy),
                label: const Text('Copy link'),
              ),
            ],
          ],
        ]),
      );
}

class ExpenseFormPage extends StatefulWidget {
  const ExpenseFormPage({
    super.key,
    required this.api,
    required this.group,
    required this.me,
    this.existing,
  });

  final FareApi api;
  final FareGroup group;
  final Member me;
  final Expense? existing;

  @override
  State<ExpenseFormPage> createState() => _ExpenseFormPageState();
}

class _ExpenseFormPageState extends State<ExpenseFormPage> {
  final _description = TextEditingController();
  final _amount = TextEditingController();
  final Map<String, TextEditingController> _exact = {};
  final Set<String> _participants = {};
  late String _payerId;
  late DateTime _spentOn;
  bool _equal = true;
  bool _saving = false;
  String? _error;
  String? _requestKey;
  String? _requestBody;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _payerId = existing?.payerId ?? widget.me.id;
    _spentOn = existing?.spentOn ?? DateTime.now();
    _description.text = existing?.description ?? '';
    _amount.text = existing == null ? '' : inputMoney(existing.amountMinor);
    _equal = existing == null;
    if (existing == null) {
      _participants.addAll(widget.group.members.map((member) => member.id));
    } else {
      _participants.addAll(existing.shares.map((share) => share.userId));
    }
    for (final member in widget.group.members) {
      int value = 0;
      if (existing != null) {
        for (final share in existing.shares) {
          if (share.userId == member.id) value = share.amountMinor;
        }
      }
      _exact[member.id] = TextEditingController(
        text: existing == null ? '' : inputMoney(value),
      );
    }
  }

  @override
  void dispose() {
    _description.dispose();
    _amount.dispose();
    for (final controller in _exact.values) {
      controller.dispose();
    }
    super.dispose();
  }

  List<ExpenseSharePreview>? _preview(int amountMinor) {
    if (_participants.isEmpty) return null;
    final ordered = _participants.toList()..sort(compareUuidLikeJava);
    if (_equal) {
      final base = amountMinor ~/ ordered.length;
      final remainder = amountMinor % ordered.length;
      return [
        for (var i = 0; i < ordered.length; i++)
          ExpenseSharePreview(ordered[i], base + (i < remainder ? 1 : 0)),
      ];
    }
    final shares = <ExpenseSharePreview>[];
    for (final id in ordered) {
      final minor = parseMoney(_exact[id]!.text);
      if (minor == null) return null;
      shares.add(ExpenseSharePreview(id, minor));
    }
    if (shares.fold<int>(0, (sum, share) => sum + share.amountMinor) !=
        amountMinor) {
      return null;
    }
    return shares;
  }

  Future<void> _reviewAndSave() async {
    final amountMinor = parseMoney(_amount.text);
    if (_description.text.trim().isEmpty ||
        amountMinor == null ||
        amountMinor <= 0) {
      setState(() => _error =
          'Enter a description and a positive amount with up to 2 decimal places.');
      return;
    }
    final shares = _preview(amountMinor);
    if (shares == null) {
      setState(() => _error = _equal
          ? 'Select at least one participant.'
          : 'Enter exact shares that total ${money(amountMinor, widget.group.currency)}.');
      return;
    }
    setState(() => _error = null);
    final approved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
            child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Review split',
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                Text(
                    '${widget.group.memberName(_payerId)} paid ${money(amountMinor, widget.group.currency)}'),
                for (final share in shares)
                  ListTile(
                    title: Text(widget.group.memberName(share.userId)),
                    trailing:
                        Text(money(share.amountMinor, widget.group.currency)),
                  ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: Text(widget.existing == null
                      ? 'Save expense'
                      : 'Save changes'),
                ),
              ]),
        )),
      ),
    );
    if (approved != true || !mounted) return;
    final body = <String, dynamic>{
      'description': _description.text.trim(),
      'amountMinor': amountMinor,
      'payerId': _payerId,
      'spentOn': DateFormat('yyyy-MM-dd').format(_spentOn),
      'splitMethod': _equal ? 'EQUAL' : 'EXACT',
      'participantIds':
          _equal ? shares.map((share) => share.userId).toList() : null,
      'shares': _equal
          ? null
          : shares
              .map((share) => {
                    'userId': share.userId,
                    'amountMinor': share.amountMinor,
                  })
              .toList(),
    };
    if (widget.existing != null)
      body['expectedVersion'] = widget.existing!.version;
    final encoded = jsonEncode(body);
    if (_requestBody != encoded) {
      _requestBody = encoded;
      _requestKey = newRequestKey();
    }
    setState(() => _saving = true);
    try {
      if (widget.existing == null) {
        await widget.api.createExpense(widget.group.id, body, _requestKey!);
      } else {
        await widget.api
            .editExpense(widget.group.id, widget.existing!.id, body);
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) setState(() => _error = friendlyError(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
            title:
                Text(widget.existing == null ? 'Add expense' : 'Edit expense')),
        body: ListView(padding: const EdgeInsets.all(20), children: [
          TextField(
            controller: _description,
            maxLength: 240,
            decoration: const InputDecoration(labelText: 'What was it for?'),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Amount (${widget.group.currency})',
              helperText: 'Use $decimalSeparator as the decimal separator',
            ),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            initialValue: _payerId,
            decoration: const InputDecoration(labelText: 'Paid by'),
            items: widget.group.members
                .map((member) => DropdownMenuItem(
                      value: member.id,
                      child: Text(member.name),
                    ))
                .toList(),
            onChanged: (value) => setState(() => _payerId = value ?? _payerId),
          ),
          const SizedBox(height: 12),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Expense date'),
            subtitle: Text(calendarDate(_spentOn)),
            trailing: const Icon(Icons.calendar_month_outlined),
            onTap: () async {
              final date = await showDatePicker(
                context: context,
                initialDate: _spentOn,
                firstDate: DateTime(2000),
                lastDate: DateTime.now().add(const Duration(days: 1)),
              );
              if (date != null) setState(() => _spentOn = date);
            },
          ),
          const Divider(),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('Equal')),
              ButtonSegment(value: false, label: Text('Exact')),
            ],
            selected: {_equal},
            onSelectionChanged: (value) => setState(() => _equal = value.first),
          ),
          const SizedBox(height: 12),
          Text('Split between', style: Theme.of(context).textTheme.titleMedium),
          for (final member in widget.group.members)
            Column(children: [
              CheckboxListTile(
                value: _participants.contains(member.id),
                title: Text(member.name),
                contentPadding: EdgeInsets.zero,
                onChanged: (checked) => setState(() {
                  if (checked == true) {
                    _participants.add(member.id);
                  } else {
                    _participants.remove(member.id);
                  }
                }),
              ),
              if (!_equal && _participants.contains(member.id))
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: TextField(
                    controller: _exact[member.id],
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                        labelText:
                            '${member.name} share (${widget.group.currency})'),
                  ),
                ),
            ]),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _saving ? null : _reviewAndSave,
            child: Text(_saving ? 'Saving…' : 'Review split'),
          ),
          const SizedBox(height: 24),
        ]),
      );
}

class ExpenseSharePreview {
  const ExpenseSharePreview(this.userId, this.amountMinor);
  final String userId;
  final int amountMinor;
}

class SettlementFormPage extends StatefulWidget {
  const SettlementFormPage(
      {super.key, required this.api, required this.group, required this.me});
  final FareApi api;
  final FareGroup group;
  final Member me;

  @override
  State<SettlementFormPage> createState() => _SettlementFormPageState();
}

class _SettlementFormPageState extends State<SettlementFormPage> {
  final _amount = TextEditingController();
  String? _recipient;
  String? _error;
  bool _saving = false;
  String? _requestKey;
  String? _requestBody;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final amountMinor = parseMoney(_amount.text);
    if (_recipient == null || amountMinor == null || amountMinor <= 0) {
      setState(
          () => _error = 'Choose a recipient and enter a positive amount.');
      return;
    }
    final body = {
      'senderId': widget.me.id,
      'recipientId': _recipient,
      'amountMinor': amountMinor,
    };
    final encoded = jsonEncode(body);
    if (_requestBody != encoded) {
      _requestBody = encoded;
      _requestKey = newRequestKey();
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.api.createSettlement(widget.group.id, body, _requestKey!);
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) setState(() => _error = friendlyError(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Record payment')),
        body: ListView(padding: const EdgeInsets.all(20), children: [
          const Text(
              'Record money you paid outside FareShare. The recipient must confirm it before balances change.'),
          const SizedBox(height: 20),
          DropdownButtonFormField<String>(
            initialValue: _recipient,
            decoration: const InputDecoration(labelText: 'Paid to'),
            items: widget.group.members
                .where((member) => member.id != widget.me.id)
                .map((member) => DropdownMenuItem(
                    value: member.id, child: Text(member.name)))
                .toList(),
            onChanged: (value) => setState(() => _recipient = value),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Amount (${widget.group.currency})',
              helperText: 'Use $decimalSeparator as the decimal separator',
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
          const SizedBox(height: 20),
          FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? 'Recording…' : 'Record as pending')),
        ]),
      );
}
