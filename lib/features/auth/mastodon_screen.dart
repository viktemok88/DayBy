import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/presentation.dart';
import 'auth_service.dart';
import 'mastodon_auth.dart';

class MastodonScreen extends StatefulWidget {
  const MastodonScreen({super.key, required this.auth, required this.register});
  final AuthService auth;
  final bool register;

  @override
  State<MastodonScreen> createState() => _MastodonScreenState();
}

class _MastodonScreenState extends State<MastodonScreen> {
  final _code = TextEditingController();
  MastodonChallenge? _challenge;
  bool _busy = false;
  bool _failed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_challenge == null && !_busy && !_failed) _prepare();
  }

  Future<void> _prepare() async {
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      _challenge = await widget.auth.mastodon.begin(
        language: Localizations.localeOf(context).languageCode,
      );
    } catch (_) {
      _failed = true;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submit() async {
    if (_busy || _challenge == null || _code.text.trim().isEmpty) return;
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      await widget.auth.completeSocialLogin(_challenge!, _code.text);
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _open(Uri url) async {
    try {
      if (await launchUrl(url, mode: LaunchMode.externalApplication)) return;
    } catch (_) {
      // Opening a browser can fail when the user has disabled external apps.
    }
    if (mounted) setState(() => _failed = true);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.l10n;
    final challenge = _challenge;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.register ? s.mastodonRegister : s.mastodonLogin),
      ),
      body: ScreenFrame(
        title: 'Mastodon',
        children: [
          Text(s.mastodonInstructions),
          if (widget.register)
            OutlinedButton.icon(
              onPressed: () =>
                  _open(Uri.https('mastodon.social', '/auth/sign_up')),
              icon: const Icon(Icons.person_add_outlined),
              label: Text(s.mastodonRegister),
            ),
          const SizedBox(height: 16),
          if (_busy) const LinearProgressIndicator(),
          if (_failed)
            Text(
              s.authFailed,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          if (challenge == null && !_busy)
            OutlinedButton(onPressed: _prepare, child: Text(s.retry)),
          if (challenge != null) ...[
            OutlinedButton.icon(
              onPressed: _busy ? null : () => _open(challenge.url),
              icon: const Icon(Icons.open_in_new),
              label: Text(s.mastodonOpen),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _code,
              enabled: !_busy,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(labelText: s.authorizationCode),
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _busy || _code.text.trim().isEmpty ? null : _submit,
              child: Text(s.continueLabel),
            ),
          ],
        ],
      ),
    );
  }
}
