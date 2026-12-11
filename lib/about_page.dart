import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

// ---------------------------------------------------------------------------
// About Us — the two people behind HallBite, with contact options.
// Opened from the "About Us" button at the bottom of the landing page.
// Email/phone taps open the phone's mail/dialer app via url_launcher;
// if no app can handle the link, the value is copied to the clipboard
// instead so the visitor is never stuck.
// ---------------------------------------------------------------------------

const String kOwnerEmail = 'wahidulhasanpiyal@gmail.com';
const String kOwnerPhone = '01777208881';
const String kAshaEmail = 'taniasultana997.asha@gmail.com';
const String kAshaPhone = '01720926665';

class AboutPage extends StatefulWidget {
  const AboutPage({super.key});

  @override
  State<AboutPage> createState() => _AboutPageState();
}

class _AboutPageState extends State<AboutPage> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _message = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _open(Uri uri, String fallbackValue) async {
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
        return;
      }
    } catch (_) {
      // fall through to the clipboard copy below
    }
    await Clipboard.setData(ClipboardData(text: fallbackValue));
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Copied: $fallbackValue')));
    }
  }

  void _sendEmail() {
    final name = _name.text.trim();
    final message = _message.text.trim();
    if (message.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Write your message first.')));
      return;
    }
    final subject = Uri.encodeComponent(
        'HallBite Contact${name.isEmpty ? '' : ' from $name'}');
    final body =
        Uri.encodeComponent('${name.isEmpty ? '' : 'From: $name\n\n'}$message');
    _open(
      Uri.parse('mailto:$kOwnerEmail?subject=$subject&body=$body'),
      kOwnerEmail,
    );
  }

  Widget _profile({
    required Widget avatar,
    required String name,
    required String email,
    required String phone,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            avatar,
            const SizedBox(height: 12),
            Text(name, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            InkWell(
              onTap: () => _open(Uri.parse('mailto:$email'), email),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.email, size: 18, color: Colors.teal),
                  const SizedBox(width: 6),
                  Flexible(child: Text(email)),
                ],
              ),
            ),
            const SizedBox(height: 6),
            InkWell(
              onTap: () => _open(Uri.parse('tel:+88$phone'), phone),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.phone, size: 18, color: Colors.teal),
                  const SizedBox(width: 6),
                  Text(phone),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('About Us')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
              'The people behind the Hall Food Token Management System.'),
          const SizedBox(height: 16),
          _profile(
            avatar: const CircleAvatar(
              radius: 60,
              backgroundImage: AssetImage('assets/piyal.jpg'),
            ),
            name: 'Wahidul Hasan Piyal',
            email: kOwnerEmail,
            phone: kOwnerPhone,
          ),
          const SizedBox(height: 12),
          _profile(
            avatar: const CircleAvatar(
              radius: 60,
              backgroundColor: Color(0xFFE4E7EC),
              child: Icon(Icons.person, size: 64, color: Color(0xFF667085)),
            ),
            name: 'Tania Sultana Asha',
            email: kAshaEmail,
            phone: kAshaPhone,
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('✉️ Contact Us',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 4),
                  const Text(
                      'Send us an email — the button opens your email app with the message ready to send.',
                      style: TextStyle(color: Colors.grey, fontSize: 12)),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _name,
                    decoration: const InputDecoration(
                      labelText: 'Your name',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _message,
                    decoration: const InputDecoration(
                      labelText: 'Your message',
                      border: OutlineInputBorder(),
                    ),
                    minLines: 3,
                    maxLines: 5,
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _sendEmail,
                    child: const Text('Send Email'),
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
