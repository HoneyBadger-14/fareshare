import 'package:flutter/material.dart';

import '../data/fare_api.dart';
import '../data/models.dart';
import '../data/money.dart';
import 'common.dart';
import 'group_forms.dart';

class GroupDetailPage extends StatefulWidget {
  const GroupDetailPage({
    super.key,
    required this.api,
    required this.initialGroup,
    required this.me,
  });

  final FareApi api;
  final FareGroup initialGroup;
  final Member me;

  @override
  State<GroupDetailPage> createState() => _GroupDetailPageState();
}

class _GroupDetailPageState extends State<GroupDetailPage> {
  late FareGroup _group = widget.initialGroup;
  List<Expense> _expenses = [];
  BalanceSummary? _balances;
  List<Settlement> _settlements = [];
  List<Activity> _activity = [];
  bool _loading = true;
  String? _error;
  final Set<String> _decidingIds = {};
  final Set<String> _reversingIds = {};

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final id = _group.id;
      final results = await Future.wait<dynamic>([
        widget.api.group(id),
        widget.api.expenses(id),
        widget.api.balances(id),
        widget.api.settlements(id),
        widget.api.activity(id),
      ]);
      if (!mounted) return;
      setState(() {
        _group = results[0] as FareGroup;
        _expenses = results[1] as List<Expense>;
        _balances = results[2] as BalanceSummary;
        _settlements = results[3] as List<Settlement>;
        _activity = results[4] as List<Activity>;
        _loading = false;
      });
    } catch (error) {
      if (mounted)
        setState(() {
          _error = friendlyError(error);
          _loading = false;
        });
    }
  }

  Future<void> _open(Widget page) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => page),
    );
    if (changed == true && mounted) _reload();
  }

  Future<void> _reverse(Expense expense) async {
    if (_reversingIds.contains(expense.id)) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reverse expense?'),
        content: Text(
            '“${expense.description}” will stay in history but stop affecting balances.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Reverse')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _reversingIds.add(expense.id));
    try {
      await widget.api.reverseExpense(_group.id, expense.id);
      if (mounted) _reload();
    } catch (error) {
      if (mounted) showError(context, error);
    } finally {
      if (mounted) setState(() => _reversingIds.remove(expense.id));
    }
  }

  Future<void> _decide(Settlement settlement, bool confirm) async {
    if (_decidingIds.contains(settlement.id)) return;
    final approved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(confirm ? 'Confirm payment received?' : 'Reject payment?'),
        content: Text(confirm
            ? 'Only confirm if you received the money outside FareShare. This will update balances.'
            : 'The payment will remain in history and will not change balances.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(confirm ? 'Confirm' : 'Reject')),
        ],
      ),
    );
    if (approved != true || !mounted) return;
    setState(() => _decidingIds.add(settlement.id));
    try {
      await widget.api.decideSettlement(settlement.id, confirm);
      if (mounted) _reload();
    } catch (error) {
      if (mounted) showError(context, error);
    } finally {
      if (mounted) setState(() => _decidingIds.remove(settlement.id));
    }
  }

  void _showMembers() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const ListTile(title: Text('Group members')),
            for (final member in _group.members)
              ListTile(
                leading: const Icon(Icons.person_outline),
                title: Text(member.name),
                subtitle: Text(member.email),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(_group.name),
              Text(_group.currency,
                  style: Theme.of(context).textTheme.labelMedium),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'Members',
              icon: const Icon(Icons.people_outline),
              onPressed: _showMembers,
            ),
            IconButton(
              tooltip: 'Invite member',
              icon: const Icon(Icons.person_add_alt_1),
              onPressed: () =>
                  _open(InvitePage(api: widget.api, group: _group)),
            ),
            IconButton(
              tooltip: 'Refresh',
              icon: const Icon(Icons.refresh),
              onPressed: _reload,
            ),
          ],
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'Expenses'),
              Tab(text: 'Balances'),
              Tab(text: 'Settlements'),
              Tab(text: 'Activity'),
            ],
          ),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? ErrorMessage(message: _error!, retry: _reload)
                : TabBarView(children: [
                    _expenseTab(),
                    _balanceTab(),
                    _settlementTab(),
                    _activityTab(),
                  ]),
        bottomNavigationBar: _loading || _error != null
            ? null
            : SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                  child: Row(children: [
                    Expanded(
                        child: FilledButton.icon(
                      onPressed: () => _open(ExpenseFormPage(
                        api: widget.api,
                        group: _group,
                        me: widget.me,
                      )),
                      icon: const Icon(Icons.add),
                      label: const Text('Add expense'),
                    )),
                    const SizedBox(width: 12),
                    Expanded(
                        child: OutlinedButton(
                      onPressed: () => _open(SettlementFormPage(
                        api: widget.api,
                        group: _group,
                        me: widget.me,
                      )),
                      child: const Text('Settle up'),
                    )),
                  ]),
                ),
              ),
      ),
    );
  }

  Widget _expenseTab() {
    if (_expenses.isEmpty) {
      return const EmptyMessage(
        icon: Icons.receipt_long_outlined,
        title: 'No expenses yet',
        detail: 'Add the first shared expense for this group.',
      );
    }
    return RefreshIndicator(
      onRefresh: _reload,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        itemCount: _expenses.length,
        itemBuilder: (context, index) {
          final expense = _expenses[index];
          final canChange =
              expense.creatorId == widget.me.id && !expense.reversed;
          return Card(
            child: ExpansionTile(
              leading:
                  Icon(expense.reversed ? Icons.undo : Icons.receipt_outlined),
              title: Text(expense.description,
                  style: expense.reversed
                      ? const TextStyle(decoration: TextDecoration.lineThrough)
                      : null),
              subtitle: Text(
                  '${_group.memberName(expense.payerId)} paid · ${calendarDate(expense.spentOn)}'),
              trailing: Text(money(expense.amountMinor, _group.currency)),
              children: [
                if (expense.reversed)
                  const ListTile(
                      title: Text('Reversed · no longer in balances')),
                for (final share in expense.shares)
                  ListTile(
                    dense: true,
                    title: Text(_group.memberName(share.userId)),
                    trailing: Text(money(share.amountMinor, _group.currency)),
                  ),
                if (canChange)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: Row(children: [
                      TextButton.icon(
                        onPressed: () => _open(ExpenseFormPage(
                          api: widget.api,
                          group: _group,
                          me: widget.me,
                          existing: expense,
                        )),
                        icon: const Icon(Icons.edit_outlined),
                        label: const Text('Edit'),
                      ),
                      TextButton.icon(
                        onPressed: _reversingIds.contains(expense.id)
                            ? null
                            : () => _reverse(expense),
                        icon: const Icon(Icons.undo),
                        label: const Text('Reverse'),
                      ),
                    ]),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _balanceTab() {
    final summary = _balances!;
    final myBalance = summary.balances[widget.me.id] ?? 0;
    return RefreshIndicator(
      onRefresh: _reload,
      child: ListView(padding: const EdgeInsets.all(16), children: [
        Card(
          color: BalanceColors.background(myBalance),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Icon(
                    myBalance > 0
                        ? Icons.south_west
                        : myBalance < 0
                            ? Icons.north_east
                            : Icons.check_circle_outline,
                    color: BalanceColors.foreground(myBalance),
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    myBalance > 0
                        ? 'You are owed'
                        : myBalance < 0
                            ? 'You owe'
                            : 'You are settled up',
                    style: TextStyle(
                      color: BalanceColors.foreground(myBalance),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ]),
                const SizedBox(height: 6),
                Text(
                  money(myBalance.abs(), _group.currency),
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: BalanceColors.foreground(myBalance),
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text('Member balances', style: Theme.of(context).textTheme.titleMedium),
        ..._group.members.map((member) {
          final balance = summary.balances[member.id] ?? 0;
          return ListTile(
            title: Text(member.name),
            subtitle: Text(
              balance > 0
                  ? 'Is owed'
                  : balance < 0
                      ? 'Owes'
                      : 'Settled up',
              style: TextStyle(color: BalanceColors.foreground(balance)),
            ),
            trailing: Text(
              money(balance.abs(), _group.currency),
              style: TextStyle(
                color: BalanceColors.foreground(balance),
                fontWeight: FontWeight.w700,
              ),
            ),
          );
        }),
        const Divider(),
        Text('Suggested payments',
            style: Theme.of(context).textTheme.titleMedium),
        if (summary.suggestions.isEmpty)
          const ListTile(title: Text('Everyone is settled up.')),
        for (final payment in summary.suggestions)
          ListTile(
            leading: const Icon(Icons.arrow_forward),
            title: Text(
                '${_group.memberName(payment.fromId)} → ${_group.memberName(payment.toId)}'),
            trailing: Text(money(payment.amountMinor, _group.currency)),
          ),
      ]),
    );
  }

  Widget _settlementTab() {
    if (_settlements.isEmpty) {
      return const EmptyMessage(
        icon: Icons.payments_outlined,
        title: 'No settlements yet',
        detail: 'Record an offline payment when money changes hands.',
      );
    }
    return RefreshIndicator(
      onRefresh: _reload,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _settlements.length,
        itemBuilder: (context, index) {
          final settlement = _settlements[index];
          final canDecide = settlement.status == 'PENDING' &&
              settlement.recipientId == widget.me.id;
          return Card(
              child: Column(children: [
            ListTile(
              leading: const Icon(Icons.payments_outlined),
              title: Text(
                  '${_group.memberName(settlement.senderId)} → ${_group.memberName(settlement.recipientId)}'),
              subtitle: Text(
                  '${settlement.status.toLowerCase()} · ${eventTime(settlement.createdAt)}'),
              trailing: Text(money(settlement.amountMinor, _group.currency)),
            ),
            if (canDecide)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                  TextButton(
                      onPressed: _decidingIds.contains(settlement.id)
                          ? null
                          : () => _decide(settlement, false),
                      child: const Text('Reject')),
                  const SizedBox(width: 8),
                  FilledButton(
                      onPressed: _decidingIds.contains(settlement.id)
                          ? null
                          : () => _decide(settlement, true),
                      child: const Text('Confirm received')),
                ]),
              ),
          ]));
        },
      ),
    );
  }

  Widget _activityTab() {
    if (_activity.isEmpty) {
      return const EmptyMessage(
        icon: Icons.history,
        title: 'No activity yet',
        detail: 'Group changes will appear here.',
      );
    }
    return RefreshIndicator(
      onRefresh: _reload,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _activity.length,
        itemBuilder: (context, index) {
          final event = _activity[index];
          final label = event.type.toLowerCase().replaceAll('_', ' ');
          return ListTile(
            leading: const Icon(Icons.history),
            title: Text('${_group.memberName(event.actorId)} · $label'),
            subtitle: Text(eventTime(event.createdAt)),
          );
        },
      ),
    );
  }
}
