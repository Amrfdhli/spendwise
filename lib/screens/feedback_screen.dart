import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../theme.dart';

/// Anonymous feedback — no sign-in, no user data collected.
///
/// Posts to a Google Form (the form's entry IDs are constants below).
/// To set this up once:
///   1. Create a Google Form with two short-answer questions:
///      "Rating (1-5)" and "Feedback".
///   2. Get the pre-filled link: form -> 3-dots menu -> "Get pre-filled link",
///      type TEST into both fields and submit the generated link.
///   3. Copy the `entry.XXXX` ids from that link into [_entryRating] and
///      [_entryFeedback], and the form's `docs.google.com/forms/d/e/.../viewform`
///      id into [_formId].
///   4. Rebuild. Responses appear in the form's Responses tab.
class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({super.key});

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  static const _formId = '1FAIpQLSfiAqU2MkDkdxseZ1G7qbwZZ6sDI46tmEBGhg2LhyJ5HZHyXA';
  static const _entryName = 'entry.10378127';
  static const _entryRating = 'entry.793005758';
  static const _entryFeedback = 'entry.1726395763';

  final _ctrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  int _stars = 0;
  bool _sending = false;

  Future<void> _send() async {
    if (_stars == 0 || _ctrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Pick a star rating and write a few words first.')));
      return;
    }
    setState(() => _sending = true);
    try {
      await http.post(
        Uri.parse('https://docs.google.com/forms/d/e/$_formId/formResponse'),
        body: {
          _entryName: _nameCtrl.text.trim(),
          _entryRating: '$_stars',
          _entryFeedback: _ctrl.text.trim(),
        },
      ).timeout(const Duration(seconds: 10));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Thanks! Feedback sent — no account needed. 💚')));
      _ctrl.clear();
      _nameCtrl.clear();
      setState(() => _stars = 0);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text(
              'Could not send (offline?). Feedback stays unsent — nothing is stored or tracked.')));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Feedback')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: AppColors.cardAlt,
            child: const Padding(
              padding: EdgeInsets.all(16),
              child: Row(children: [
                Icon(Icons.privacy_tip_outlined, color: AppColors.primary),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'No sign-in, no account, no personal data. '
                    'Your comment is sent anonymously — that is all we store.',
                    style: TextStyle(color: AppColors.subtext, height: 1.4),
                  ),
                ),
              ]),
            ),
          ),
          const SizedBox(height: 20),
          const Text('How is SpendWise for you?',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 1; i <= 5; i++)
                IconButton(
                  iconSize: 36,
                  icon: Icon(
                    i <= _stars ? Icons.star : Icons.star_border,
                    color: AppColors.warn,
                  ),
                  onPressed: () => setState(() => _stars = i),
                ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _nameCtrl,
            maxLength: 30,
            decoration: const InputDecoration(
              labelText: 'Your name (optional — shown with your feedback)',
              hintText: 'e.g. Ammar',
            ),
          ),
          TextField(
            controller: _ctrl,
            maxLines: 5,
            maxLength: 500,
            decoration: const InputDecoration(
              hintText: 'What works? What annoys you? What should we build next?',
            ),
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: _sending ? null : _send,
            icon: _sending
                ? const SizedBox(
                    width: 18, height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.send, size: 18),
            label: Text(_sending ? 'Sending…' : 'Send anonymously'),
          ),
        ],
      ),
    );
  }
}
