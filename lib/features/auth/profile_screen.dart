import 'package:material_ui/material_ui.dart';

import '../../app/presentation.dart';
import '../planner/ui/title_dialog.dart';
import 'auth_screen.dart';
import 'auth_service.dart';
import 'mastodon_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({
    super.key,
    required this.auth,
    required this.onSettings,
  });
  final AuthService auth;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final strings = context.l10n;
    final theme = Theme.of(context);
    final user = auth.user;
    final social = auth.socialProfile;
    final name = user?.displayName ?? social?.name;
    final title = name != null && name.isNotEmpty
        ? name
        : user?.email ?? user?.phoneNumber ?? strings.guest;
    final providers = user?.providerData
        .map(
          (provider) => switch (provider.providerId) {
            'password' => strings.email,
            'phone' => strings.phone,
            'google.com' => 'Google',
            'facebook.com' => 'Facebook',
            _ => provider.providerId,
          },
        )
        .toSet();
    const fallback = Icon(Icons.person_outline_rounded, size: 33);
    return ScreenFrame(
      title: strings.profile,
      action: OutlinedButton.icon(
        onPressed: onSettings,
        icon: const Icon(Icons.settings_outlined),
        label: Text(strings.settings),
      ),
      children: [
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 31,
                    child: user?.photoURL != null
                        ? ClipOval(
                            child: Image.network(
                              user!.photoURL!,
                              width: 62,
                              height: 62,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => fallback,
                            ),
                          )
                        : fallback,
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: theme.textTheme.titleLarge),
                        if (social != null) Text(social.handle),
                        if (user != null)
                          Text(
                            user.email ?? strings.noEmail,
                            style: TextStyle(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 15),
              Text(
                strings.localData,
                style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
              ),
              if (!auth.signedIn && auth.state != AuthState.connecting) ...[
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          MastodonScreen(auth: auth, register: true),
                    ),
                  ),
                  child: Text(strings.mastodonRegister),
                ),
                OutlinedButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          MastodonScreen(auth: auth, register: false),
                    ),
                  ),
                  child: Text(strings.mastodonLogin),
                ),
              ],
              if (auth.state == AuthState.connecting) ...[
                const SizedBox(height: 10),
                Text(strings.firebaseLoading),
              ] else if (auth.state == AuthState.ready && !auth.signedIn) ...[
                const SizedBox(height: 15),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: FilledButton.icon(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => AuthScreen(auth: auth),
                      ),
                    ),
                    icon: const Icon(Icons.login_rounded),
                    label: Text(strings.login),
                  ),
                ),
              ] else if (user != null) ...[
                if (providers != null && providers.isNotEmpty) ...[
                  const SizedBox(height: 15),
                  Text(
                    strings.linkedProviders,
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(providers.join(' · ')),
                ],
                const SizedBox(height: 15),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      icon: const Icon(Icons.edit_outlined),
                      label: Text(strings.editProfile),
                      onPressed: () => showTitleDialog(
                        context,
                        title: strings.editProfile,
                        fieldLabel: strings.name,
                        submitLabel: strings.save,
                        maxLength: 60,
                        initialValue: name,
                        onSubmit: (value) async {
                          try {
                            await auth.updateDisplayName(value);
                            return true;
                          } catch (_) {
                            return false;
                          }
                        },
                      ),
                    ),
                    if (user.email != null &&
                        user.providerData.any(
                          (item) => item.providerId == 'password',
                        ))
                      OutlinedButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => AuthScreen(
                              auth: auth,
                              initialForm: AuthForm.reset,
                            ),
                          ),
                        ),
                        child: Text(strings.resetPassword),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
