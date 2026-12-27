import 'package:flutter/material.dart';

import '../market_theme.dart';
import '../repositories/portal_accounts.dart';

const _labels = ['Overview', 'Vendors', 'Users', 'Activity Log'];
const _icons = [
  Icons.home_outlined,
  Icons.storefront_outlined,
  Icons.people_outline,
  Icons.receipt_long_outlined,
];
const _tint = Color(0xfff3e4f6);

String _field(PortalRow row, List<String> keys, [String fallback = '—']) {
  for (final key in keys) {
    final value = row[key]?.toString().trim();
    if (value != null && value.isNotEmpty) return value;
  }
  return fallback;
}

String _name(PortalRow row) =>
    _field(row, ['storeName', 'name', 'fullName', 'displayName']);
String _status(PortalRow row) =>
    _field(row, ['status', 'approvalStatus']).toUpperCase();
bool _pending(PortalRow row) =>
    {'PENDING', 'PENDING_REVIEW'}.contains(_status(row));

String _date(BuildContext context, PortalRow row) {
  final raw =
      _field(row, ['createdAt', 'requestedAt', 'joinedAt', 'timestamp']);
  final date = DateTime.tryParse(raw)?.toLocal();
  if (date == null) return raw;
  final localizations = MaterialLocalizations.of(context);
  return localizations.formatMediumDate(date) +
      ' · ' +
      localizations.formatTimeOfDay(TimeOfDay.fromDateTime(date));
}

Future<String?> _rejectReason(BuildContext context) {
  var reason = '';
  final form = GlobalKey<FormState>();
  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Reject application'),
      content: Form(
          key: form,
          child: TextFormField(
            decoration: const InputDecoration(labelText: 'Reason'),
            maxLines: 3,
            onChanged: (value) => reason = value.trim(),
            validator: (_) => reason.isEmpty ? 'Enter a reason' : null,
          )),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel')),
        FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) Navigator.pop(context, reason);
            },
            child: const Text('Reject application')),
      ],
    ),
  );
}

class SuperAdminScreen extends StatefulWidget {
  const SuperAdminScreen({super.key, required this.onSignOut});
  final VoidCallback onSignOut;

  @override
  State<SuperAdminScreen> createState() => _SuperAdminScreenState();
}

class _SuperAdminScreenState extends State<SuperAdminScreen> {
  final _api = PortalAccounts.instance;
  late Future<void> _load;
  var _vendors = <PortalRow>[];
  var _users = <PortalRow>[];
  var _events = <PortalRow>[];
  var _metrics = <String, dynamic>{};
  int _section = 0;
  int _generation = 0;
  PortalRow? _review;
  bool _vendorReview = false;
  bool _savingDecision = false;

  @override
  void initState() {
    super.initState();
    _load = _fetch();
  }

  Future<void> _fetch() async {
    final generation = ++_generation;
    final results = await Future.wait<Object>([
      _api.accounts(true),
      _api.accounts(false),
      _api.activity(),
      _api.metrics(),
    ]);
    if (!mounted || generation != _generation) return;
    _vendors = results[0] as List<PortalRow>;
    _users = results[1] as List<PortalRow>;
    _events = results[2] as List<PortalRow>;
    _metrics = results[3] as PortalRow;
  }

  void _select(int index) => setState(() {
        _section = index;
        _review = null;
      });
  void _reload() => setState(() => _load = _fetch());
  void _open(PortalRow row, bool vendor) => setState(() {
        _section = vendor ? 1 : 2;
        _review = row;
        _vendorReview = vendor;
      });

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 1000;
    return Scaffold(
      appBar: AppBar(
        title: const Text('BaishakheeMarket', overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
              onPressed: () => _select(3),
              icon: const Icon(Icons.notifications_none),
              tooltip: 'Recent activity'),
          PopupMenuButton<String>(
            tooltip: 'Super Admin account',
            icon: const Icon(Icons.account_circle_outlined),
            onSelected: (_) => widget.onSignOut(),
            itemBuilder: (_) =>
                const [PopupMenuItem(value: 'logout', child: Text('Sign out'))],
          ),
        ],
      ),
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: _section,
              onDestinationSelected: _select,
              destinations: [
                for (var index = 0; index < _labels.length; index++)
                  NavigationDestination(
                      icon: Icon(_icons[index]),
                      label: index == 3 ? 'Activity' : _labels[index]),
              ],
            ),
      body: Row(children: [
        if (wide)
          SizedBox(
              width: 218,
              child: Material(
                  color: marketInk,
                  child: ListView(
                    padding: const EdgeInsets.all(12),
                    children: [
                      for (var index = 0; index < _labels.length; index++)
                        ListTile(
                          leading: Icon(_icons[index], color: Colors.white),
                          title: Text(_labels[index],
                              style: const TextStyle(color: Colors.white)),
                          selected: _section == index,
                          selectedTileColor: marketAccent,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                          onTap: () => _select(index),
                        ),
                    ],
                  ))),
        Expanded(
            child: _review != null
                ? _Review(
                    key: ValueKey(_review),
                    row: _review!,
                    vendor: _vendorReview,
                    close: () => setState(() => _review = null),
                    changed: () {
                      setState(() => _review = null);
                      _reload();
                    })
                : FutureBuilder<void>(
                    future: _load,
                    builder: (context, snapshot) {
                      if (snapshot.connectionState != ConnectionState.done) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      if (snapshot.hasError)
                        return Center(
                            child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(snapshot.error.toString(),
                                textAlign: TextAlign.center),
                            TextButton(
                                onPressed: _reload, child: const Text('Retry')),
                          ],
                        ));
                      return _dashboard(wide);
                    })),
      ]),
    );
  }

  Widget _dashboard(bool wide) {
    final pendingVendors = _vendors.where(_pending).toList();
    final pendingUsers = _users.where(_pending).toList();
    final today = DateTime.now();
    final todayCount = _events.where((event) {
      final timestamp =
          DateTime.tryParse(_field(event, ['createdAt', 'timestamp']))
              ?.toLocal();
      return timestamp != null && DateUtils.isSameDay(timestamp, today);
    }).length;
    return ListView(
      key: ValueKey(_section),
      padding: EdgeInsets.all(wide ? 24 : 14),
      children: [
        Text(_section == 0 ? 'Super Admin Dashboard' : _labels[_section],
            style: Theme.of(context)
                .textTheme
                .headlineMedium
                ?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        if (_section == 0) ...[
          GridView.count(
            physics: const NeverScrollableScrollPhysics(),
            shrinkWrap: true,
            crossAxisCount: wide ? 4 : 2,
            mainAxisExtent: 94,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            children: [
              _metric('Total Vendors',
                  _metrics['totalVendors'] ?? _vendors.length, _icons[1], 1),
              _metric('Total Users', _metrics['totalUsers'] ?? _users.length,
                  _icons[2], 2),
              _metric(
                  'Pending Approvals',
                  _metrics['pendingApprovals'] ??
                      pendingVendors.length + pendingUsers.length,
                  Icons.schedule_outlined,
                  null),
              _metric('Today’s Activity',
                  _metrics['todayActivity'] ?? todayCount, Icons.bar_chart, 3),
            ],
          ),
          const SizedBox(height: 16),
          if (wide)
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                  child: _queue(pendingVendors.take(3), true, preview: true)),
              const SizedBox(width: 12),
              Expanded(
                  child: _queue(pendingUsers.take(3), false, preview: true)),
            ])
          else ...[
            _queue(pendingVendors.take(3), true, preview: true),
            _queue(pendingUsers.take(3), false, preview: true),
          ],
        ],
        if (_section == 1) _queue(_vendors, true),
        if (_section == 2) _queue(_users, false),
        if (_section == 3) _Activity(events: _events),
      ],
    );
  }

  Widget _metric(String label, Object value, IconData icon, int? section) =>
      Card(
        color: _tint,
        margin: EdgeInsets.zero,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: InkWell(
          onTap: section == null ? null : () => _select(section),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: marketPrimary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: marketPrimary, size: 26),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(label,
                          style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade700,
                              fontWeight: FontWeight.bold)),
                      const SizedBox(height: 2),
                      Text(value.toString(),
                          style: const TextStyle(
                              fontSize: 22,
                              color: marketInk,
                              fontWeight: FontWeight.w900)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );

  Future<void> _quickDecision(PortalRow row, bool vendor, bool approve) async {
    if (_savingDecision) return;
    final reason = approve ? '' : await _rejectReason(context);
    if (!mounted || reason == null || _savingDecision) return;
    setState(() => _savingDecision = true);
    try {
      final id = _field(row, vendor ? ['id', 'vendorId'] : ['id', 'userId']);
      await _api.decide(id, vendor, approve, reason);
      if (mounted) _reload();
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.toString())));
    } finally {
      if (mounted) setState(() => _savingDecision = false);
    }
  }

  Widget _pillButton(bool approve, PortalRow row, bool vendor) => InkWell(
        onTap:
            _savingDecision ? null : () => _quickDecision(row, vendor, approve),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: approve ? const Color(0xffE8F5E9) : const Color(0xffFFEBEE),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color:
                  approve ? const Color(0xff81C784) : const Color(0xffE57373),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                approve ? Icons.check : Icons.close,
                size: 14,
                color:
                    approve ? const Color(0xff2E7D32) : const Color(0xffC62828),
              ),
              const SizedBox(width: 4),
              Text(
                approve ? 'Approve' : 'Reject',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: approve
                      ? const Color(0xff2E7D32)
                      : const Color(0xffC62828),
                ),
              ),
            ],
          ),
        ),
      );

  Widget _queue(Iterable<PortalRow> rows, bool vendor,
          {bool preview = false}) =>
      Card(
          clipBehavior: Clip.antiAlias,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Material(
                  color: _tint,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    child: Row(
                      children: [
                        Icon(vendor ? _icons[1] : _icons[2],
                            color: marketPrimary, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                              vendor ? 'Vendor Approvals' : 'User Approvals',
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: marketInk)),
                        ),
                        if (preview)
                          TextButton(
                              onPressed: () => _select(vendor ? 1 : 2),
                              child: const Text('View all →',
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: marketPrimary)))
                      ],
                    ),
                  )),
              // Table Header Row
              Container(
                color: Colors.grey.shade50,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: Text(
                        vendor ? 'Vendor (Store)' : 'User (Customer)',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey.shade700),
                      ),
                    ),
                    Expanded(
                      flex: 1,
                      child: Text(
                        'Location',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey.shade700),
                      ),
                    ),
                    Expanded(
                      flex: 1,
                      child: Text(
                        'Requested On',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey.shade700),
                      ),
                    ),
                    const SizedBox(width: 150),
                  ],
                ),
              ),
              const Divider(height: 1),
              if (rows.isEmpty)
                const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(
                        child: Text('No accounts to display.',
                            style: TextStyle(color: Colors.grey))))
              else
                ...rows.expand((row) => [
                      InkWell(
                        onTap: () => _open(row, vendor),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                          child: Row(
                            children: [
                              Expanded(
                                flex: 2,
                                child: Row(
                                  children: [
                                    _Avatar(row: row, vendor: vendor),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(_name(row),
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 14,
                                                  color: marketInk)),
                                          const SizedBox(height: 2),
                                          Text(
                                            _field(
                                                row,
                                                vendor
                                                    ? [
                                                        'category',
                                                        'businessCategory'
                                                      ]
                                                    : ['phone', 'email']),
                                            style: TextStyle(
                                                fontSize: 12,
                                                color: Colors.grey.shade600),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Expanded(
                                flex: 1,
                                child: Text(
                                  _field(row, ['location', 'city', 'address']),
                                  style: const TextStyle(fontSize: 13),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Expanded(
                                flex: 1,
                                child: Text(
                                  _date(context, row),
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade700),
                                ),
                              ),
                              SizedBox(
                                width: 150,
                                child: _pending(row)
                                    ? Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.end,
                                        children: [
                                          _pillButton(true, row, vendor),
                                          const SizedBox(width: 6),
                                          _pillButton(false, row, vendor),
                                        ],
                                      )
                                    : Align(
                                        alignment: Alignment.centerRight,
                                        child: TextButton(
                                          onPressed: () => _open(row, vendor),
                                          child: const Text('Details'),
                                        ),
                                      ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const Divider(height: 1),
                    ]),
            ],
          ));
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.row, required this.vendor, this.radius = 20});
  final PortalRow row;
  final bool vendor;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final image =
        Uri.tryParse(_field(row, ['imageUrl', 'logoUrl', 'avatarUrl'], ''));
    return CircleAvatar(
      radius: radius,
      backgroundColor: _tint,
      foregroundColor: marketPrimary,
      foregroundImage:
          image != null && image.scheme == 'https' && image.hasAuthority
              ? NetworkImage(image.toString())
              : null,
      child: Icon(vendor ? Icons.storefront_outlined : Icons.person_outline,
          size: radius),
    );
  }
}

class _Review extends StatefulWidget {
  const _Review(
      {super.key,
      required this.row,
      required this.vendor,
      required this.close,
      required this.changed});
  final PortalRow row;
  final bool vendor;
  final VoidCallback close;
  final VoidCallback changed;

  @override
  State<_Review> createState() => _ReviewState();
}

class _ReviewState extends State<_Review> {
  late Future<PortalRow> _load;
  bool _activity = false;
  bool _busy = false;
  String? _error;

  String get _id =>
      _field(widget.row, widget.vendor ? ['id', 'vendorId'] : ['id', 'userId']);

  @override
  void initState() {
    super.initState();
    _load = PortalAccounts.instance.details(_id, widget.vendor);
  }

  Future<void> _decide(bool approve) async {
    if (_busy) return;
    var reason = '';
    if (!approve) {
      final result = await _rejectReason(context);
      if (!mounted || result == null) return;
      reason = result;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await PortalAccounts.instance.decide(_id, widget.vendor, approve, reason);
      if (mounted) widget.changed();
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<PortalRow>(
      future: _load,
      builder: (context, snapshot) {
        final row = snapshot.data ?? widget.row;
        return ListView(padding: const EdgeInsets.all(16), children: [
          Row(children: [
            BackButton(onPressed: _busy ? null : widget.close),
            Expanded(
                child: Text(widget.vendor ? 'Vendor Review' : 'User Review',
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall
                        ?.copyWith(fontWeight: FontWeight.bold))),
          ]),
          if (snapshot.connectionState != ConnectionState.done)
            const LinearProgressIndicator(),
          if (snapshot.hasError)
            TextButton(
                onPressed: () => setState(() => _load =
                    PortalAccounts.instance.details(_id, widget.vendor)),
                child: const Text('Could not load account details. Retry')),
          if (!widget.vendor) ...[
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Details')),
                ButtonSegment(value: true, label: Text('Activity'))
              ],
              selected: {_activity},
              onSelectionChanged: (values) =>
                  setState(() => _activity = values.first),
            ),
            const SizedBox(height: 10),
          ],
          if (_activity)
            _Activity(
                events: row['activity'] == null
                    ? []
                    : PortalAccounts.rows(row['activity']))
          else
            Card(
                child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(children: [
                      ListTile(
                        leading: _Avatar(
                            row: row, vendor: widget.vendor, radius: 29),
                        title: Text(_name(row),
                            style: Theme.of(context).textTheme.titleLarge),
                        subtitle: Align(
                            alignment: Alignment.centerLeft,
                            child: Chip(
                                label: Text(_pending(row)
                                    ? 'Pending Review'
                                    : _status(row)),
                                backgroundColor: _tint)),
                      ),
                      if (widget.vendor) ...[
                        _detail(Icons.storefront_outlined, 'Category',
                            _field(row, ['category', 'businessCategory'])),
                        _detail(Icons.person_outline, 'Owner Name',
                            _field(row, ['ownerName', 'contactName'])),
                      ] else
                        _detail(
                            Icons.person_outline, 'Customer Name', _name(row)),
                      _detail(Icons.phone_outlined, 'Phone',
                          _field(row, ['phone', 'phoneNumber'])),
                      _detail(
                          Icons.mail_outline, 'Email', _field(row, ['email'])),
                      _detail(
                          Icons.location_on_outlined,
                          widget.vendor ? 'Business Address' : 'Address',
                          _field(
                              row, ['address', 'businessAddress', 'location'])),
                      _detail(
                          Icons.currency_rupee,
                          widget.vendor
                              ? 'Store Value (Est.)'
                              : 'Total Order Value (Est.)',
                          _field(
                              row,
                              widget.vendor
                                  ? ['storeValue', 'estimatedStoreValue']
                                  : ['totalOrderValue', 'lifetimeSpend'])),
                      _detail(
                          Icons.calendar_today_outlined,
                          widget.vendor ? 'Requested On' : 'Joined On',
                          _date(context, row)),
                    ]))),
          if (_error != null)
            Text(_error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error)),
          if (_pending(row) && snapshot.hasData && !_activity) ...[
            const SizedBox(height: 16),
            Row(children: [
              Expanded(
                  child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xff2E7D32),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: _busy ? null : () => _decide(true),
                      icon: const Icon(Icons.check, size: 20),
                      label: const Text('Approve',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16)))),
              const SizedBox(width: 12),
              Expanded(
                  child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xffFFEBEE),
                        foregroundColor: const Color(0xffC62828),
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: _busy ? null : () => _decide(false),
                      icon: const Icon(Icons.close, size: 20),
                      label: const Text('Reject',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16)))),
            ]),
          ],
        ]);
      });

  Widget _detail(IconData icon, String label, String value) => ListTile(
        dense: true,
        leading: Icon(icon, color: marketPrimary),
        title: Text(label),
        subtitle:
            Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
      );
}

class _Activity extends StatelessWidget {
  const _Activity({required this.events});
  final List<PortalRow> events;

  @override
  Widget build(BuildContext context) => Card(
          child: Column(children: [
        if (events.isEmpty) const ListTile(title: Text('No activity yet.')),
        for (final event in events)
          ListTile(
            leading: const Icon(Icons.history, color: marketPrimary),
            title: Text(
                _field(event, ['title', 'action', 'eventType', 'description'])),
            subtitle: Text([
              _field(event, ['accountName', 'reason'], ''),
              _date(context, event),
            ].where((value) => value.isNotEmpty).join(' · ')),
          ),
      ]));
}
