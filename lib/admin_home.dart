import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'about_page.dart';
import 'services.dart';

class AdminHome extends StatefulWidget {
  final AppUser user;
  const AdminHome({super.key, required this.user});

  @override
  State<AdminHome> createState() => _AdminHomeState();
}

class _AdminHomeState extends State<AdminHome> {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    // First admin run seeds the 5 halls (same as the website).
    Db.seedHallsIfEmpty(widget.user).catchError((_) {});
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _DashboardTab(user: widget.user),
      _ApprovalsTab(user: widget.user),
      const _StudentsTab(),
      const _PricesTab(),
      _ReportTab(user: widget.user),
      _VerifyTab(user: widget.user),
      _NoticeTab(user: widget.user),
      _MessagesTab(user: widget.user),
    ];
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.people),
            tooltip: 'About Us',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AboutPage()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: () => FirebaseAuth.instance.signOut(),
          ),
        ],
      ),
      body: pages[_tab],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.dashboard), label: 'Dashboard'),
          NavigationDestination(
              icon: Icon(Icons.fact_check), label: 'Approvals'),
          NavigationDestination(icon: Icon(Icons.people), label: 'Students'),
          NavigationDestination(
              icon: Icon(Icons.price_change), label: 'Prices'),
          NavigationDestination(icon: Icon(Icons.bar_chart), label: 'Report'),
          NavigationDestination(
              icon: Icon(Icons.qr_code_scanner), label: 'Verify'),
          NavigationDestination(icon: Icon(Icons.campaign), label: 'Notice'),
          NavigationDestination(icon: Icon(Icons.chat), label: 'Messages'),
        ],
      ),
    );
  }
}

Widget _statCard(String label, String value) => Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value,
                style:
                    const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            Text(label, style: const TextStyle(color: Colors.grey)),
          ],
        ),
      ),
    );

// ---------------------------------------------------------------- Dashboard
class _DashboardTab extends StatelessWidget {
  final AppUser user;
  const _DashboardTab({required this.user});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<MealToken>>(
      stream: Db.allTokens(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) {
          return Center(
              child: Text(authErrorText(snap.error!),
                  style: const TextStyle(color: Colors.red)));
        }
        final tokens = snap.data ?? [];
        final today = todayStr();
        final todayTokens = tokens.where((t) => t.date == today).toList();
        final todaySales = todayTokens
            .where((t) => t.isPaid)
            .fold<int>(0, (s, t) => s + t.price);
        final unpaid = tokens.where((t) => t.isUnpaid).toList();
        final unpaidAmt = unpaid.fold<int>(0, (s, t) => s + t.price);
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            StreamBuilder<List<AppUser>>(
              stream: Db.allStudents(),
              builder: (context, s2) => Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                          child: _statCard(
                              'Total Students', '${s2.data?.length ?? 0}')),
                      Expanded(
                          child: _statCard("Today's Lunch Tokens",
                              '${todayTokens.where((t) => t.mealType == 'lunch').length}')),
                    ],
                  ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                          child: _statCard("Today's Dinner Tokens",
                              '${todayTokens.where((t) => t.mealType == 'dinner').length}')),
                      Expanded(
                          child: _statCard("Today's Sales", taka(todaySales))),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text('Sales by hall (all time)',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            ...kHalls.map((h) {
              final ts = tokens.where((t) => t.hall == h).toList();
              final rev =
                  ts.where((t) => t.isPaid).fold<int>(0, (s, t) => s + t.price);
              final lunch = ts.where((t) => t.mealType == 'lunch').length;
              final dinner = ts.where((t) => t.mealType == 'dinner').length;
              final maxN = tokens.isEmpty ? 1 : tokens.length;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      SizedBox(width: 60, child: Text(h)),
                      Expanded(
                        child: LinearProgressIndicator(
                          value: ts.length / maxN,
                          minHeight: 12,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text('${ts.length} · ${taka(rev)}'),
                    ]),
                    Text('   Lunch $lunch · Dinner $dinner',
                        style:
                            const TextStyle(color: Colors.grey, fontSize: 12)),
                  ],
                ),
              );
            }),
            const SizedBox(height: 8),
            Card(
              color: Colors.amber.shade50,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Text(
                    'Unpaid / pending: ${unpaid.length} tokens · ${taka(unpaidAmt)}\nRevenue counts paid tokens only.'),
              ),
            ),
            if (unpaid.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('Unpaid follow-up list',
                  style: Theme.of(context).textTheme.titleMedium),
              ...unpaid.take(20).map((t) => ListTile(
                    dense: true,
                    title: Text('${t.studentName} (${t.studentId})'),
                    subtitle: Text(
                        '${t.tokenId} · ${t.hall} · ${t.mealType} · ${t.date}'),
                    trailing: Text(taka(t.price)),
                  )),
            ],
          ],
        );
      },
    );
  }
}

// ---------------------------------------------------------------- Approvals
class _ApprovalsTab extends StatelessWidget {
  final AppUser user;
  const _ApprovalsTab({required this.user});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<MealToken>>(
      stream: Db.allTokens(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) {
          return Center(child: Text(authErrorText(snap.error!)));
        }
        final pending =
            (snap.data ?? []).where((t) => t.status == 'pending').toList();
        if (pending.isEmpty) {
          return const Center(child: Text('No pending approvals 🎉'));
        }
        return ListView.builder(
          itemCount: pending.length,
          itemBuilder: (context, i) {
            final t = pending[i];
            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: ListTile(
                title: Text('${t.studentName} · ${taka(t.price)}'),
                subtitle: Text(
                    '${t.tokenId}\n${t.hall} · ${t.mealType} · ${t.date} · ${t.studentId}'),
                isThreeLine: true,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.check_circle, color: Colors.green),
                      tooltip: 'Approve',
                      onPressed: () async {
                        try {
                          await Db.approveToken(t.tokenId);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                                content: Text(
                                    '${t.tokenId} approved — now UNUSED.')));
                          }
                        } catch (e) {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(authErrorText(e))));
                          }
                        }
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.cancel, color: Colors.red),
                      tooltip: 'Reject (delete)',
                      onPressed: () async {
                        final ok = await showDialog<bool>(
                          context: context,
                          builder: (_) => AlertDialog(
                            title: const Text('Reject this request?'),
                            content: Text(
                                'Reject and delete the pending token ${t.tokenId}?'),
                            actions: [
                              TextButton(
                                  onPressed: () =>
                                      Navigator.pop(context, false),
                                  child: const Text('Keep')),
                              FilledButton(
                                  onPressed: () => Navigator.pop(context, true),
                                  child: const Text('Reject & delete')),
                            ],
                          ),
                        );
                        if (ok == true) {
                          try {
                            await Db.rejectToken(t.tokenId);
                          } catch (e) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text(authErrorText(e))));
                            }
                          }
                        }
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

// ----------------------------------------------------------------- Students
class _StudentsTab extends StatefulWidget {
  const _StudentsTab();

  @override
  State<_StudentsTab> createState() => _StudentsTabState();
}

class _StudentsTabState extends State<_StudentsTab> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            decoration: const InputDecoration(
                labelText: 'Search name, ID, hall or email…',
                prefixIcon: Icon(Icons.search)),
            onChanged: (v) => setState(() => _q = v.toLowerCase()),
          ),
        ),
        Expanded(
          child: StreamBuilder<List<AppUser>>(
            stream: Db.allStudents(),
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snap.hasError) {
                return Center(child: Text(authErrorText(snap.error!)));
              }
              var list = snap.data ?? [];
              if (_q.isNotEmpty) {
                list = list
                    .where((s) =>
                        s.name.toLowerCase().contains(_q) ||
                        s.studentId.toLowerCase().contains(_q) ||
                        s.hall.toLowerCase().contains(_q) ||
                        s.email.toLowerCase().contains(_q))
                    .toList();
              }
              if (list.isEmpty) {
                return const Center(child: Text('No students found.'));
              }
              return StreamBuilder<List<MealToken>>(
                stream: Db.allTokens(),
                builder: (context, tSnap) {
                  final counts = <String, int>{};
                  for (final t in tSnap.data ?? []) {
                    counts[t.ownerUid] = (counts[t.ownerUid] ?? 0) + 1;
                  }
                  return ListView.builder(
                    itemCount: list.length,
                    itemBuilder: (context, i) {
                      final s = list[i];
                      return ListTile(
                        leading: CircleAvatar(
                            child: Text(s.name.isEmpty
                                ? '?'
                                : s.name[0].toUpperCase())),
                        title: Text('${s.name} · ${s.hall}'),
                        subtitle: Text('${s.studentId} · ${s.email}'),
                        trailing: Text('${counts[s.uid] ?? 0} tokens'),
                      );
                    },
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

// ------------------------------------------------------------------- Prices
class _PricesTab extends StatefulWidget {
  const _PricesTab();

  @override
  State<_PricesTab> createState() => _PricesTabState();
}

class _PricesTabState extends State<_PricesTab> {
  final Map<String, TextEditingController> _lunch = {};
  final Map<String, TextEditingController> _dinner = {};
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    Db.loadHalls().then((halls) {
      if (!mounted) return;
      setState(() {
        for (final h in kHalls) {
          _lunch[h] = TextEditingController(text: '${halls[h]!.lunchPrice}');
          _dinner[h] = TextEditingController(text: '${halls[h]!.dinnerPrice}');
        }
        _loaded = true;
      });
    }).catchError((e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(authErrorText(e))));
      }
    });
  }

  @override
  void dispose() {
    for (final c in _lunch.values) {
      c.dispose();
    }
    for (final c in _dinner.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    try {
      for (final h in kHalls) {
        final l = int.tryParse(_lunch[h]!.text.trim()) ?? kDefaultLunchPrice;
        final d = int.tryParse(_dinner[h]!.text.trim()) ?? kDefaultDinnerPrice;
        await Db.savePrice(h, l, d);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Prices saved — new buys use them immediately.')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(authErrorText(e))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded) return const Center(child: CircularProgressIndicator());
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ...kHalls.map((h) => Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    SizedBox(
                        width: 60,
                        child: Text(h,
                            style:
                                const TextStyle(fontWeight: FontWeight.bold))),
                    Expanded(
                      child: TextField(
                        controller: _lunch[h],
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Lunch ৳'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _dinner[h],
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'Dinner ৳'),
                      ),
                    ),
                  ],
                ),
              ),
            )),
        const SizedBox(height: 12),
        FilledButton(onPressed: _save, child: const Text('Save prices')),
      ],
    );
  }
}

// ------------------------------------------------------------------- Report
class _ReportTab extends StatelessWidget {
  final AppUser user;
  const _ReportTab({required this.user});

  String _csv(List<MealToken> tokens) {
    final rows = <String>[
      'tokenId,studentId,studentName,hall,mealType,price,date,status,paymentMethod,paymentStatus'
    ];
    for (final t in tokens) {
      rows.add([
        t.tokenId,
        t.studentId,
        t.studentName,
        t.hall,
        t.mealType,
        '${t.price}',
        t.date,
        t.status,
        t.paymentMethod,
        t.paymentStatus
      ].join(','));
    }
    return rows.join('\n');
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<MealToken>>(
      stream: Db.allTokens(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) {
          return Center(child: Text(authErrorText(snap.error!)));
        }
        final tokens = snap.data ?? [];
        final paid = tokens.where((t) => t.isPaid).toList();
        final total = paid.fold<int>(0, (s, t) => s + t.price);
        final monthPrefix = todayStr().substring(0, 7);
        final monthTotal = paid
            .where((t) => t.date.startsWith(monthPrefix))
            .fold<int>(0, (s, t) => s + t.price);
        // Daily breakdown over paid tokens.
        final byDate = <String, List<MealToken>>{};
        for (final t in paid) {
          byDate.putIfAbsent(t.date, () => []).add(t);
        }
        final dates = byDate.keys.toList()..sort((a, b) => b.compareTo(a));
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Text(
                    'Confirmed revenue (paid only)\nTotal: ${taka(total)} · This month: ${taka(monthTotal)}\nPaid tokens: ${paid.length} of ${tokens.length}'),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Text('Daily sales',
                    style: Theme.of(context).textTheme.titleMedium),
                const Spacer(),
                OutlinedButton.icon(
                  icon: const Icon(Icons.copy),
                  label: const Text('Copy CSV'),
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: _csv(tokens)));
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                          content: Text(
                              'CSV copied — paste it into Excel / Google Sheets.')));
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (dates.isEmpty)
              const Text('No paid sales yet.')
            else
              ...dates.map((d) {
                final ts = byDate[d]!;
                final lunch = ts.where((t) => t.mealType == 'lunch').length;
                final dinner = ts.where((t) => t.mealType == 'dinner').length;
                final sum = ts.fold<int>(0, (s, t) => s + t.price);
                return ListTile(
                  dense: true,
                  title: Text(d),
                  subtitle: Text('Lunch $lunch · Dinner $dinner'),
                  trailing: Text(taka(sum)),
                );
              }),
          ],
        );
      },
    );
  }
}

// ------------------------------------------------------------------- Verify
class _VerifyTab extends StatefulWidget {
  final AppUser user;
  const _VerifyTab({required this.user});

  @override
  State<_VerifyTab> createState() => _VerifyTabState();
}

class _VerifyTabState extends State<_VerifyTab> {
  final _input = TextEditingController();
  bool _busy = false;
  Widget? _result;

  Future<void> _scan() async {
    final value = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const ScannerPage()),
    );
    if (value == null || !mounted) return;
    _input.text = value;
    _check(id: value);
  }

  Future<void> _check({bool markUsed = false, String? id}) async {
    setState(() {
      _busy = true;
      _result = null;
    });
    try {
      // Hard block lives inside Db.verifyLookup: non-admins are refused
      // before any Firestore read (this tab only exists for admins anyway).
      final t =
          await Db.verifyLookup(user: widget.user, tokenId: id ?? _input.text);
      if (!mounted) return;
      if (t == null) {
        setState(() => _result = _notice(
            'INVALID — no token found for "${_input.text.trim()}".',
            Colors.red));
        return;
      }
      if (t.status == 'pending') {
        setState(() => _result = _notice(
            'PENDING — ${t.tokenId} (${t.mealType}, ${t.date}) is awaiting admin payment approval. Do not serve yet.',
            Colors.amber.shade800));
        return;
      }
      if (t.status == 'used') {
        setState(() => _result = _notice(
            'ALREADY USED — ${t.tokenId} was used at ${t.usedAt ?? 'an earlier time'}. Do not serve again.',
            Colors.red));
        return;
      }
      if (markUsed) {
        await Db.markUsed(t.tokenId);
        if (!mounted) return;
        setState(() => _result = _notice(
            'VALID — MARKED USED ✓\n${t.tokenId} · ${t.studentName} · ${t.hall} · ${t.mealType} · ${t.date} · ${taka(t.price)}\nServe the meal. This token can never be used again.',
            Colors.green));
        return;
      }
      setState(() => _result = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _notice(
                  'VALID — UNUSED\n${t.tokenId} · ${t.studentName} · ${t.hall} · ${t.mealType} · ${t.date} · ${taka(t.price)}',
                  Colors.green),
              const SizedBox(height: 10),
              FilledButton(
                onPressed: () => _check(markUsed: true, id: t.tokenId),
                child: const Text('Mark as used & serve'),
              ),
            ],
          ));
    } catch (e) {
      if (mounted) {
        setState(() => _result = _notice(authErrorText(e), Colors.red));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _notice(String text, Color color) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color.withOpacity(0.08),
          border: Border.all(color: color),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(text, style: TextStyle(color: color)),
      );

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
            'For canteen staff / admins. Scan the student\'s token QR with the camera, or type the Token ID.'),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _busy ? null : _scan,
          icon: const Icon(Icons.qr_code_scanner),
          label: const Text('Scan QR with camera'),
          style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14)),
        ),
        const SizedBox(height: 10),
        const Center(
            child: Text('— or type the Token ID —',
                style: TextStyle(color: Colors.grey))),
        const SizedBox(height: 10),
        TextField(
          controller: _input,
          decoration: const InputDecoration(
              labelText: 'Token ID', hintText: 'e.g. HFT-20261109-…'),
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: _busy ? null : () => _check(),
          child: Text(_busy ? 'Checking…' : 'Check token'),
        ),
        const SizedBox(height: 16),
        if (_result != null) _result!,
      ],
    );
  }
}

// ------------------------------------------------------------- QR Scanner
class ScannerPage extends StatefulWidget {
  const ScannerPage({super.key});

  @override
  State<ScannerPage> createState() => _ScannerPageState();
}

class _ScannerPageState extends State<ScannerPage> {
  bool _handled = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scan token QR')),
      body: Stack(
        children: [
          MobileScanner(
            onDetect: (capture) {
              if (_handled) return;
              for (final code in capture.barcodes) {
                final value = code.rawValue?.trim();
                if (value != null && value.isNotEmpty) {
                  _handled = true;
                  Navigator.pop(context, value);
                  return;
                }
              }
            },
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              margin: const EdgeInsets.all(20),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'Point the camera at the student\'s token QR code',
                style: TextStyle(color: Colors.white, fontSize: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------ Notices
class _NoticeTab extends StatefulWidget {
  final AppUser user;
  const _NoticeTab({required this.user});

  @override
  State<_NoticeTab> createState() => _NoticeTabState();
}

class _NoticeTabState extends State<_NoticeTab> {
  final _text = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_text.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Write the notice message first.')));
      return;
    }
    setState(() => _sending = true);
    try {
      await Db.postNotice(admin: widget.user, message: _text.text);
      _text.clear();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Notice sent — all users can see it now.')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(authErrorText(e))));
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _delete(Notice n) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete this notice?'),
        content: Text(n.message),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Keep')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true) {
      try {
        await Db.deleteNotice(n.id);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(authErrorText(e))));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Send a notice',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 4),
                const Text(
                    'Only admins see this box. The message appears on the Notice Board of every user.',
                    style: TextStyle(color: Colors.grey, fontSize: 12)),
                const SizedBox(height: 12),
                TextField(
                  controller: _text,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Notice message',
                    hintText: 'e.g. Tomorrow lunch will be served from 1 PM',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: _sending ? null : _send,
                  icon: const Icon(Icons.send),
                  label: Text(_sending ? 'Sending…' : 'Send notice'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text('Notice Board', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        StreamBuilder<List<Notice>>(
          stream: Db.notices(),
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snap.hasError) {
              return Text(authErrorText(snap.error!),
                  style: const TextStyle(color: Colors.red));
            }
            final list = snap.data ?? [];
            if (list.isEmpty) {
              return const Text('No notices yet — send the first one above.');
            }
            return Column(
              children: list
                  .map((n) => Card(
                        child: ListTile(
                          leading:
                              const Icon(Icons.campaign, color: Colors.orange),
                          title: Text(n.message),
                          subtitle: Text('${n.authorName} · ${n.dateLabel}'),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline,
                                color: Colors.red),
                            tooltip: 'Delete notice',
                            onPressed: () => _delete(n),
                          ),
                        ),
                      ))
                  .toList(),
            );
          },
        ),
      ],
    );
  }
}

// ------------------------------------------------------------------ Messages
/// Admin inbox: every student's conversation thread, newest activity
/// first. ANY admin sees the same inbox and can reply in any thread.
class _MessagesTab extends StatelessWidget {
  final AppUser user;
  const _MessagesTab({required this.user});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<ChatMessage>>(
      stream: Db.allMessages(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.hasError) {
          return Center(
              child: Text(authErrorText(snap.error!),
                  style: const TextStyle(color: Colors.red)));
        }
        final all = snap.data ?? [];
        if (all.isEmpty) {
          return const Center(
              child: Text('No messages yet.\nWhen a student writes from '
                  'their panel, the conversation appears here.'));
        }
        // Group into threads by studentUid; keep the latest message of
        // each thread for the list row.
        final threads = <String, List<ChatMessage>>{};
        for (final m in all) {
          threads.putIfAbsent(m.studentUid, () => []).add(m);
        }
        final summaries = threads.values.toList()
          ..sort((a, b) => b.last.createdAt.compareTo(a.last.createdAt));
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Student conversations',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            const Text('Tap a student to open the thread and reply.',
                style: TextStyle(color: Colors.grey, fontSize: 12)),
            const SizedBox(height: 8),
            ...summaries.map((thread) {
              final last = thread.last;
              return Card(
                child: ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.person)),
                  title: Text('${last.studentName} (${last.studentId})'),
                  subtitle: Text(
                    '${last.hall} · ${last.fromStudent ? last.studentName : 'Admin'}: ${last.text}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: Text(last.timeLabel,
                      style: const TextStyle(fontSize: 10, color: Colors.grey)),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => _ChatThreadPage(
                        admin: user,
                        studentUid: last.studentUid,
                        studentName: last.studentName,
                        studentId: last.studentId,
                        hall: last.hall,
                      ),
                    ),
                  ),
                ),
              );
            }),
          ],
        );
      },
    );
  }
}

/// One student ↔ admin thread, opened from the admin inbox.
class _ChatThreadPage extends StatefulWidget {
  final AppUser admin;
  final String studentUid;
  final String studentName;
  final String studentId;
  final String hall;
  const _ChatThreadPage({
    required this.admin,
    required this.studentUid,
    required this.studentName,
    required this.studentId,
    required this.hall,
  });

  @override
  State<_ChatThreadPage> createState() => _ChatThreadPageState();
}

class _ChatThreadPageState extends State<_ChatThreadPage> {
  final TextEditingController _reply = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _reply.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _reply.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      await Db.sendMessage(
        sender: widget.admin,
        studentUid: widget.studentUid,
        studentName: widget.studentName,
        studentId: widget.studentId,
        hall: widget.hall,
        text: text,
      );
      _reply.clear();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.studentName} (${widget.studentId})'),
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<List<ChatMessage>>(
              stream: Db.threadMessages(widget.studentUid),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.hasError) {
                  return Center(
                      child: Text(authErrorText(snap.error!),
                          style: const TextStyle(color: Colors.red)));
                }
                final list = snap.data ?? [];
                if (list.isEmpty) {
                  return const Center(child: Text('No messages yet.'));
                }
                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: list
                      .map((m) =>
                          _adminChatBubble(m, m.senderUid == widget.admin.uid))
                      .toList(),
                );
              },
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _reply,
                      decoration: const InputDecoration(
                        labelText: 'Reply to the student…',
                        border: OutlineInputBorder(),
                      ),
                      minLines: 1,
                      maxLines: 3,
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: _sending ? null : _send,
                    child: const Text('Send'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One chat bubble for the admin side. [mine] = written by THIS admin;
/// other admins' replies show their name, like the student's messages.
Widget _adminChatBubble(ChatMessage m, bool mine) => Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 3),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        constraints: const BoxConstraints(maxWidth: 300),
        decoration: BoxDecoration(
          color: mine ? Colors.teal.shade100 : Colors.grey.shade200,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment:
              mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            if (!mine)
              Text(m.senderName,
                  style: const TextStyle(
                      fontSize: 11, fontWeight: FontWeight.bold)),
            Text(m.text),
            Text(m.timeLabel,
                style: const TextStyle(fontSize: 10, color: Colors.grey)),
          ],
        ),
      ),
    );
