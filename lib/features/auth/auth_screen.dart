import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/presentation.dart';
import '../../l10n/generated/app_localizations.dart';
import 'auth_service.dart';

enum AuthForm { signIn, register, reset, phone }

class AuthScreen extends StatefulWidget {
  const AuthScreen({
    super.key,
    required this.auth,
    this.initialForm = AuthForm.signIn,
  });
  final AuthService auth;
  final AuthForm initialForm;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _code = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  late AuthForm _form = widget.initialForm;
  PhoneChallenge? _challenge;
  bool _busy = false;
  bool _hidePassword = true;
  String? _message;
  bool _messageIsError = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialForm == AuthForm.reset) {
      _email.text = widget.auth.user?.email ?? '';
    }
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _name.dispose();
    _phone.dispose();
    _code.dispose();
    super.dispose();
  }

  void _show(AuthForm form) => setState(() {
    _form = form;
    _challenge = null;
    _password.clear();
    _code.clear();
    _message = null;
  });

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await action();
    } catch (error) {
      if (!mounted) return;
      final message = _authError(context.l10n, error);
      setState(() {
        _message = message;
        _messageIsError = true;
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _submit() => _run(() async {
    if (!_formKey.currentState!.validate()) return;
    switch (_form) {
      case AuthForm.signIn:
        await widget.auth.signIn(_email.text, _password.text);
        if (mounted) Navigator.of(context).pop();
      case AuthForm.register:
        final nameSaved = await widget.auth.register(
          _name.text,
          _email.text,
          _password.text,
        );
        if (!nameSaved && mounted) {
          showFailure(context, context.l10n.profileNameSaveFailed);
        }
        if (mounted) Navigator.of(context).pop();
      case AuthForm.reset:
        await widget.auth.resetPassword(_email.text);
        if (mounted) {
          setState(() {
            _message = context.l10n.resetSent;
            _messageIsError = false;
          });
        }
      case AuthForm.phone:
        if (_challenge case final PhoneChallenge active) {
          await active.confirm(_code.text);
          if (mounted) Navigator.of(context).pop();
        } else {
          final challenge = await widget.auth.requestPhoneCode(
            _phone.text.trim(),
            isActive: () => mounted,
          );
          if (!mounted) return;
          if (challenge == null) {
            Navigator.of(context).pop();
          } else {
            setState(() => _challenge = challenge);
          }
        }
    }
  });

  Future<void> _social(Future<void> Function() signIn) => _run(() async {
    await signIn();
    if (mounted) Navigator.of(context).pop();
  });

  @override
  Widget build(BuildContext context) {
    final strings = context.l10n;
    final title = switch (_form) {
      AuthForm.signIn => strings.login,
      AuthForm.register => strings.register,
      AuthForm.reset => strings.resetPassword,
      AuthForm.phone => strings.usePhone,
    };
    return Scaffold(
      appBar: AppBar(title: const Text('DayBy')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Panel(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        title,
                        style: Theme.of(context).textTheme.headlineLarge,
                      ),
                      const SizedBox(height: 20),
                      if (_form == AuthForm.register) ...[
                        TextFormField(
                          controller: _name,
                          enabled: !_busy,
                          textCapitalization: TextCapitalization.words,
                          autofillHints: const [AutofillHints.name],
                          maxLength: 60,
                          decoration: InputDecoration(
                            labelText: strings.name,
                            counterText: '',
                          ),
                          validator: (value) =>
                              value == null || value.trim().isEmpty
                              ? strings.enterTitle
                              : null,
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (_form != AuthForm.phone) ...[
                        TextFormField(
                          controller: _email,
                          enabled: !_busy,
                          keyboardType: TextInputType.emailAddress,
                          autofillHints: const [AutofillHints.email],
                          decoration: InputDecoration(labelText: strings.email),
                          validator: (value) =>
                              RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                  .hasMatch(value?.trim() ?? '')
                              ? null
                              : strings.invalidEmail,
                        ),
                      ],
                      if (_form == AuthForm.signIn ||
                          _form == AuthForm.register) ...[
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _password,
                          enabled: !_busy,
                          obscureText: _hidePassword,
                          autofillHints: [
                            _form == AuthForm.register
                                ? AutofillHints.newPassword
                                : AutofillHints.password,
                          ],
                          decoration: InputDecoration(
                            labelText: strings.password,
                            suffixIcon: IconButton(
                              tooltip: _hidePassword
                                  ? strings.showPassword
                                  : strings.hidePassword,
                              onPressed: () => setState(
                                () => _hidePassword = !_hidePassword,
                              ),
                              icon: Icon(
                                _hidePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                            ),
                          ),
                          validator: (value) => (value?.length ?? 0) < 6
                              ? strings.invalidPassword
                              : null,
                        ),
                      ],
                      if (_form == AuthForm.phone)
                        if (_challenge == null)
                          TextFormField(
                            controller: _phone,
                            enabled: !_busy,
                            keyboardType: TextInputType.phone,
                            autofillHints: const [
                              AutofillHints.telephoneNumber,
                            ],
                            decoration: InputDecoration(
                              labelText: strings.phone,
                              helperText: strings.phoneFormat,
                            ),
                            validator: (value) =>
                                RegExp(r'^\+[1-9]\d{6,14}$')
                                    .hasMatch(value?.trim() ?? '')
                                ? null
                                : strings.phoneFormat,
                          )
                        else
                          TextFormField(
                            controller: _code,
                            enabled: !_busy,
                            keyboardType: TextInputType.number,
                            autofillHints: const [AutofillHints.oneTimeCode],
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            maxLength: 6,
                            decoration: InputDecoration(
                              labelText: strings.smsCode,
                            ),
                            validator: (value) =>
                                value?.length == 6 ? null : strings.invalidCode,
                          ),
                      if (_message case final String message) ...[
                        const SizedBox(height: 12),
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            message,
                            style: TextStyle(
                              color: _messageIsError
                                  ? Theme.of(context).colorScheme.error
                                  : null,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: _busy ? null : _submit,
                        child: _busy
                            ? const SizedBox.square(
                                dimension: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(switch (_form) {
                                AuthForm.reset => strings.sendReset,
                                AuthForm.phone =>
                                  _challenge == null
                                      ? strings.sendCode
                                      : strings.confirmCode,
                                _ => title,
                              }),
                      ),
                      if (_form == AuthForm.signIn) ...[
                        const SizedBox(height: 8),
                        TextButton(
                          onPressed: _busy ? null : () => _show(AuthForm.reset),
                          child: Text(strings.forgotPassword),
                        ),
                        TextButton(
                          onPressed: _busy
                              ? null
                              : () => _show(AuthForm.register),
                          child: Text(strings.register),
                        ),
                        if (widget.auth.googleEnabled)
                          OutlinedButton(
                            onPressed: _busy
                                ? null
                                : () => _social(widget.auth.signInGoogle),
                            child: Text(strings.useGoogle),
                          ),
                        if (widget.auth.facebookEnabled)
                          OutlinedButton(
                            onPressed: _busy
                                ? null
                                : () => _social(widget.auth.signInFacebook),
                            child: Text(strings.useFacebook),
                          ),
                        if (widget.auth.phoneEnabled)
                          OutlinedButton(
                            onPressed: _busy
                                ? null
                                : () => _show(AuthForm.phone),
                            child: Text(strings.usePhone),
                          ),
                      ] else ...[
                        if (_challenge != null)
                          TextButton(
                            onPressed: _busy
                                ? null
                                : () => _show(AuthForm.phone),
                            child: Text(strings.changeNumber),
                          ),
                        TextButton(
                          onPressed: _busy
                              ? null
                              : () => _show(AuthForm.signIn),
                          child: Text(strings.login),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

String? _authError(AppLocalizations strings, Object error) {
  if (error is GoogleSignInException &&
      error.code == GoogleSignInExceptionCode.canceled) {
    return null;
  }
  if (error is! FirebaseAuthException) return strings.authFailed;
  return switch (error.code) {
    'popup-closed-by-user' ||
    'cancelled-popup-request' ||
    'web-context-canceled' => null,
    'invalid-credential' ||
    'wrong-password' ||
    'user-not-found' => strings.invalidCredentials,
    'invalid-email' => strings.invalidEmail,
    'email-already-in-use' ||
    'account-exists-with-different-credential' => strings.emailInUse,
    'weak-password' => strings.weakPassword,
    'network-request-failed' => strings.authNetwork,
    'operation-not-allowed' ||
    'unauthorized-domain' => strings.authProviderDisabled,
    'invalid-phone-number' => strings.phoneFormat,
    'invalid-verification-code' => strings.authInvalidCode,
    'session-expired' || 'code-expired' => strings.authCodeExpired,
    'too-many-requests' || 'quota-exceeded' => strings.authRateLimited,
    'requires-recent-login' => strings.authRecentLogin,
    _ => strings.authFailed,
  };
}
