import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'about_page.dart';
import 'services.dart';

class StudentHome extends StatefulWidget {
  final AppUser user;
  const StudentHome({super.key, required this.user});

  @override
  State<StudentHome> createState() => _StudentHomeState();
}

class _StudentHomeState extends State<StudentHome> {
  String _meal = 'lunch';
  String _method = 'online';
  DateTime _date = DateTime.now();
  bool _buying = false;
  Map<String, HallInfo>? _halls;

  @override
  void initState() {
    super.initState();
    Db.loadHalls().then((h) {
      if (mounted) setState(() => _halls = h);
    }).catchError((_) {});
  }

  int get _price {
    final h = _halls?[widget.user.hall];
    if (h == null) {
      return _meal == 'lunch' ? kDefaultLunchPrice : kDefaultDinnerPrice;
    }
    return h.priceFor(_meal);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _buy() async {
    setState(() => _buying = true);
    try {
      final token = await Db.buyToken(
        user: widget.user,
        meal: _meal,
        date: dateStr(_date),
        method: _method,
      );
      if (!mounted) return;
      if (_method == 'online') {
        await showDialog<void>(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text('Payment SIMULATED'),
            content: Text(
                'No live SSLCOMMERZ gateway is connected yet, so ${taka(token.price)} is marked paid as a simulation.\nWith a real gateway, this token would be issued only after the gateway confirms payment server-side.'),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('OK'))
            ],
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(
                'Request saved as PENDING. Pay ${taka(token.price)} at the hall office — an admin will approve it, then your token becomes UNUSED.')));
      }
      if (mounted) {
        Navigator.push(context,
            MaterialPageRoute(builder: (_) => TokenDetailPage(token: token)));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(authErrorText(e))));
      }
    } finally {
      if (mounted) setState(() => _buying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final u = widget.user;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Student Panel'),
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
      // Messenger-style floating button: chat no longer sits inside the
      // panel — tapping this opens the full-screen chat with the admins.
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => StudentChatPage(user: u)),
        ),
        tooltip: 'Message Admin',
        child: const Icon(Icons.messenger),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Welcome, ${u.name}!',
              style: Theme.of(context).textTheme.titleLarge),
          Text('${u.studentId} · ${u.hall} · ${u.email}',
              style: const TextStyle(color: Colors.grey)),
          const SizedBox(height: 16),
          Card(
            color: Colors.amber.shade50,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.campaign, color: Colors.orange),
                      const SizedBox(width: 8),
                      Text('Notice Board',
                          style: Theme.of(context).textTheme.titleMedium),
                    ],
                  ),
                  const SizedBox(height: 8),
                  StreamBuilder<List<Notice>>(
                    stream: Db.notices(),
                    builder: (context, snap) {
                      if (snap.connectionState == ConnectionState.waiting) {
                        return const Text('Loading notices…');
                      }
                      if (snap.hasError) {
                        return const Text('Notices could not be loaded.');
                      }
                      final list = snap.data ?? [];
                      if (list.isEmpty) {
                        return const Text('No notices yet.');
                      }
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: list
                            .take(5)
                            .map((n) => Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 4),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(n.message),
                                      Text('${n.authorName} · ${n.dateLabel}',
                                          style: const TextStyle(
                                              color: Colors.grey,
                                              fontSize: 12)),
                                    ],
                                  ),
                                ))
                            .toList(),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Buy a token',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 12),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'lunch', label: Text('🍱 Lunch')),
                      ButtonSegment(value: 'dinner', label: Text('🍽️ Dinner')),
                    ],
                    selected: {_meal},
                    onSelectionChanged: (s) => setState(() => _meal = s.first),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: Text('Date: ${dateStr(_date)}')),
                      OutlinedButton(
                          onPressed: _pickDate, child: const Text('Pick date')),
                    ],
                  ),
                  DropdownButtonFormField<String>(
                    value: _method,
                    isExpanded: true,
                    decoration:
                        const InputDecoration(labelText: 'Payment method'),
                    items: const [
                      DropdownMenuItem(
                          value: 'online',
                          child: Text('Online (SSLCOMMERZ — simulated)',
                              overflow: TextOverflow.ellipsis)),
                      DropdownMenuItem(
                          value: 'manual',
                          child: Text('Manual — pay at hall office',
                              overflow: TextOverflow.ellipsis)),
                    ],
                    onChanged: (v) => setState(() => _method = v ?? 'online'),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _buying ? null : _buy,
                    child: Text(_buying
                        ? 'Please wait…'
                        : 'Buy ${_meal == 'lunch' ? 'Lunch' : 'Dinner'} Token — ${taka(_price)}'),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                      'One token per meal, per date. Manual payments stay Pending until an admin approves them.',
                      style: TextStyle(color: Colors.grey, fontSize: 12)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text('My Tokens', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          StreamBuilder<List<MealToken>>(
            stream: Db.myTokens(u.uid),
            builder: (context, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snap.hasError) {
                return Text(authErrorText(snap.error!),
                    style: const TextStyle(color: Colors.red));
              }
              final tokens = snap.data ?? [];
              if (tokens.isEmpty) {
                return const Text('No tokens yet — buy your first one above.');
              }
              return Column(
                children: tokens
                    .map((t) => Card(
                          child: ListTile(
                            leading: Icon(
                                t.mealType == 'lunch'
                                    ? Icons.lunch_dining
                                    : Icons.dinner_dining,
                                color: t.status == 'used'
                                    ? Colors.grey
                                    : Colors.orange),
                            title: Text('${t.tokenId} · ${taka(t.price)}'),
                            subtitle: Text(
                                '${t.mealType} · ${t.date} · ${t.status} · payment: ${t.paymentStatus}'),
                            trailing: const Icon(Icons.qr_code_2),
                            onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => TokenDetailPage(token: t))),
                          ),
                        ))
                    .toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class TokenDetailPage extends StatelessWidget {
  final MealToken token;
  const TokenDetailPage({super.key, required this.token});

  Color get _statusColor {
    switch (token.status) {
      case 'used':
        return Colors.grey;
      case 'pending':
        return Colors.amber.shade800;
      default:
        return Colors.green;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Token')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: QrImageView(
              data: token.tokenId,
              version: QrVersions.auto,
              size: 220,
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: SelectableText(token.tokenId,
                style: Theme.of(context).textTheme.titleMedium),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _row('Student', '${token.studentName} (${token.studentId})'),
                  _row('Hall', token.hall),
                  _row('Meal', token.mealType),
                  _row('Date', token.date),
                  _row('Price', taka(token.price)),
                  _row('Payment',
                      '${token.paymentMethod} · ${token.paymentStatus}'),
                  Row(children: [
                    const SizedBox(width: 90, child: Text('Status')),
                    Chip(
                        label: Text(token.status.toUpperCase()),
                        backgroundColor: _statusColor.withOpacity(0.15),
                        labelStyle: TextStyle(color: _statusColor)),
                  ]),
                  if (token.usedAt != null) _row('Used at', token.usedAt!),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
              'Show this QR / Token ID at the canteen. Verification and marking a token as used is done by an admin at the desk.',
              style: TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _row(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          SizedBox(width: 90, child: Text(k)),
          Expanded(child: Text(v)),
        ]),
      );
}

/// One chat bubble. [mine] = written by the person looking at the screen
/// (right side, teal); the other side is grey, with the sender's name.
Widget _chatBubble(ChatMessage m, bool mine) => Align(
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

// ------------------------------------------------------------------ Chat
/// Full-screen student ↔ admin chat, opened from the floating Messenger-
/// style button on the Student Panel.
class StudentChatPage extends StatefulWidget {
  final AppUser user;
  const StudentChatPage({super.key, required this.user});

  @override
  State<StudentChatPage> createState() => _StudentChatPageState();
}

class _StudentChatPageState extends State<StudentChatPage> {
  final TextEditingController _text = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _text.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    try {
      final u = widget.user;
      await Db.sendMessage(
        sender: u,
        studentUid: u.uid,
        studentName: u.name,
        studentId: u.studentId,
        hall: u.hall,
        text: text,
      );
      _text.clear();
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
    final u = widget.user;
    return Scaffold(
      appBar: AppBar(title: const Text('Message Admin')),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<List<ChatMessage>>(
              stream: Db.threadMessages(u.uid),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.hasError) {
                  return const Center(
                      child: Text('Messages could not be loaded.'));
                }
                final list = snap.data ?? [];
                if (list.isEmpty) {
                  return const Center(
                    child: Text(
                        'No messages yet — say hello!\nAny admin can reply here.',
                        textAlign: TextAlign.center),
                  );
                }
                // reverse: true keeps the newest message at the bottom.
                return ListView(
                  reverse: true,
                  padding: const EdgeInsets.all(16),
                  children: list.reversed
                      .map((m) => _chatBubble(m, m.senderUid == u.uid))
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
                      controller: _text,
                      decoration: const InputDecoration(
                        labelText: 'Write a message…',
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
