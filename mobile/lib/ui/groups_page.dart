import 'package:flutter/material.dart';

import '../data/fare_api.dart';
import '../data/models.dart';
import '../data/money.dart';
import 'common.dart';
import 'group_detail_page.dart';

class GroupsPage extends StatefulWidget {
  const GroupsPage({super.key, required this.api, required this.onSignOut});
  final FareApi api;
  final VoidCallback onSignOut;

  @override
  State<GroupsPage> createState() => _GroupsPageState();
}

class _GroupsPageState extends State<GroupsPage> {
  Member? _me;
  List<FareGroup> _groups = [];
  Map<String, int> _myBalances = {};
  bool _loading = true;
  String? _error;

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
      final me = await widget.api.me();
      final groups = await widget.api.groups();
      final summaries = await Future.wait(groups.map((group) async {
        try {
          return await widget.api.balances(group.id);
        } catch (_) {
          return null;
        }
      }));
      if (!mounted) return;
      setState(() {
        _me = me;
        _groups = groups;
        _myBalances = {
          for (var i = 0; i < groups.length; i++)
            if (summaries[i] != null)
              groups[i].id: summaries[i]!.balances[me.id] ?? 0,
        };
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

  Future<void> _openGroup(FareGroup group) async {
    if (_me == null) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) =>
          GroupDetailPage(api: widget.api, initialGroup: group, me: _me!),
    ));
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Your groups'),
        actions: [
          IconButton(
            tooltip: 'Join with invitation token',
            icon: const Icon(Icons.link_rounded),
            onPressed: () async {
              final group = await Navigator.of(context).push<FareGroup>(
                MaterialPageRoute(
                    builder: (_) => JoinGroupPage(api: widget.api)),
              );
              if (group != null && mounted) {
                await _reload();
                if (mounted) _openGroup(group);
              }
            },
          ),
          PopupMenuButton<String>(
            tooltip: 'Account menu',
            onSelected: (value) {
              if (value == 'signOut') widget.onSignOut();
            },
            itemBuilder: (_) => [
              PopupMenuItem(
                  enabled: false,
                  child: Text(_me?.email ?? widget.api.devEmail)),
              const PopupMenuItem(
                  value: 'signOut', child: Text('Leave dev session')),
            ],
          ),
        ],
      ),
      floatingActionButton: _me == null
          ? null
          : FloatingActionButton.extended(
              onPressed: () async {
                final group = await Navigator.of(context).push<FareGroup>(
                  MaterialPageRoute(
                      builder: (_) => CreateGroupPage(api: widget.api)),
                );
                if (group != null && mounted) {
                  await _reload();
                  if (mounted) _openGroup(group);
                }
              },
              icon: const Icon(Icons.add),
              label: const Text('New group'),
            ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? ErrorMessage(message: _error!, retry: _reload)
              : _groups.isEmpty
                  ? const EmptyMessage(
                      icon: Icons.groups_outlined,
                      title: 'No groups yet',
                      detail:
                          'Create a group or join one with an invitation token.',
                    )
                  : RefreshIndicator(
                      onRefresh: _reload,
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                        itemCount: _groups.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final group = _groups[index];
                          final balance = _myBalances[group.id];
                          return Card(
                            child: ListTile(
                              leading: CircleAvatar(
                                  child: Text(group.name
                                      .substring(0, 1)
                                      .toUpperCase())),
                              title: Text(group.name),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                      '${group.currency} · ${group.members.length} members'),
                                  if (balance != null)
                                    Text(
                                      balance > 0
                                          ? 'You are owed ${money(balance, group.currency)}'
                                          : balance < 0
                                              ? 'You owe ${money(-balance, group.currency)}'
                                              : 'Settled up',
                                      style: TextStyle(
                                        color:
                                            BalanceColors.foreground(balance),
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                ],
                              ),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () => _openGroup(group),
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}

class CreateGroupPage extends StatefulWidget {
  const CreateGroupPage({super.key, required this.api});
  final FareApi api;

  @override
  State<CreateGroupPage> createState() => _CreateGroupPageState();
}

class _CreateGroupPageState extends State<CreateGroupPage> {
  final _name = TextEditingController();
  List<Country>? _countries;
  String? _country;
  String? _currency;
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadCountries();
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _loadCountries() async {
    try {
      final countries = await widget.api.countries();
      if (mounted) setState(() => _countries = countries);
    } catch (error) {
      if (mounted) setState(() => _error = friendlyError(error));
    }
  }

  Future<void> _save() async {
    if (_saving || _name.text.trim().isEmpty || _currency == null) {
      setState(() => _error = 'Enter a group name and choose a currency.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final group = await widget.api.createGroup(_name.text.trim(), _currency!);
      if (mounted) Navigator.of(context).pop(group);
    } catch (error) {
      if (mounted) setState(() => _error = friendlyError(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final countries = _countries;
    final currencies = countries == null
        ? <String>[]
        : countries.map((country) => country.currency).toSet().toList()
      ..sort();
    return Scaffold(
      appBar: AppBar(title: const Text('Create group')),
      body: countries == null && _error == null
          ? const Center(child: CircularProgressIndicator())
          : countries == null
              ? ErrorMessage(message: _error!, retry: _loadCountries)
              : ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    TextField(
                      controller: _name,
                      maxLength: 120,
                      decoration: const InputDecoration(
                          labelText: 'Group name', hintText: 'Summer trip'),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _country,
                      isExpanded: true,
                      decoration: const InputDecoration(
                          labelText: 'Country (suggests a currency)'),
                      items: countries
                          .map((country) => DropdownMenuItem(
                                value: country.code,
                                child: Text(country.name),
                              ))
                          .toList(),
                      onChanged: (value) => setState(() {
                        _country = value;
                        for (final country in countries) {
                          if (country.code == value)
                            _currency = country.currency;
                        }
                      }),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      key: ValueKey(_currency),
                      initialValue: _currency,
                      decoration:
                          const InputDecoration(labelText: 'Group currency'),
                      items: currencies
                          .map((code) =>
                              DropdownMenuItem(value: code, child: Text(code)))
                          .toList(),
                      onChanged: (value) => setState(() => _currency = value),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                        'The currency cannot be changed after creating this group.'),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(_error!,
                          style: TextStyle(
                              color: Theme.of(context).colorScheme.error)),
                    ],
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: _saving ? null : _save,
                      child: Text(_saving ? 'Creating…' : 'Create group'),
                    ),
                  ],
                ),
    );
  }
}

class JoinGroupPage extends StatefulWidget {
  const JoinGroupPage({super.key, required this.api});
  final FareApi api;

  @override
  State<JoinGroupPage> createState() => _JoinGroupPageState();
}

class _JoinGroupPageState extends State<JoinGroupPage> {
  final _token = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _token.dispose();
    super.dispose();
  }

  Future<void> _accept() async {
    final raw = _token.text.trim();
    final token = raw.contains('token=')
        ? Uri.tryParse(raw)?.queryParameters['token'] ?? raw
        : raw;
    if (token.isEmpty) {
      setState(() => _error = 'Paste an invitation link or token.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final group = await widget.api.acceptInvite(token);
      if (mounted) Navigator.of(context).pop(group);
    } catch (error) {
      if (mounted) setState(() => _error = friendlyError(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Join a group')),
        body: ListView(padding: const EdgeInsets.all(20), children: [
          const Text(
              'Sign in with the email address that received the invitation, then paste its link or token.'),
          const SizedBox(height: 20),
          TextField(
            controller: _token,
            minLines: 1,
            maxLines: 3,
            decoration:
                const InputDecoration(labelText: 'Invitation link or token'),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
          const SizedBox(height: 20),
          FilledButton(
              onPressed: _saving ? null : _accept,
              child: Text(_saving ? 'Joining…' : 'Accept invitation')),
        ]),
      );
}
