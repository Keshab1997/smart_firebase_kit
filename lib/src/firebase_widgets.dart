import 'package:flutter/material.dart';

import 'firebase_auth_controller.dart';
import 'firebase_strings.dart';
import 'firestore_user_store.dart';

class FirebaseAuthSheet extends StatefulWidget {
  final SmartFirebaseAuthController controller;
  final FirebaseKitStrings strings;
  final bool linkExistingGuest;

  const FirebaseAuthSheet({
    super.key,
    required this.controller,
    this.strings = const FirebaseKitStrings(),
    this.linkExistingGuest = false,
  });

  static Future<bool> show(
    BuildContext context, {
    required SmartFirebaseAuthController controller,
    FirebaseKitStrings strings = const FirebaseKitStrings(),
    bool linkExistingGuest = false,
  }) async {
    final res = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => FirebaseAuthSheet(
        controller: controller,
        strings: strings,
        linkExistingGuest: linkExistingGuest,
      ),
    );
    return res ?? false;
  }

  @override
  State<FirebaseAuthSheet> createState() => _FirebaseAuthSheetState();
}

class _FirebaseAuthSheetState extends State<FirebaseAuthSheet> {
  final TextEditingController _email = TextEditingController();
  final TextEditingController _password = TextEditingController();
  bool _signUpMode = false;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    final inset = MediaQuery.viewInsetsOf(context).bottom;
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final title = widget.linkExistingGuest
            ? s.linkGuestTitle
            : (_signUpMode ? s.signUpTitle : s.signInTitle);
        return Padding(
          padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + inset),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                ),
                const SizedBox(height: 12),
                if (!widget.controller.isConfigured)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      s.safeOfflineBanner,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                TextField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: s.emailLabel,
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _password,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: s.passwordLabel,
                    border: const OutlineInputBorder(),
                  ),
                ),
                if (widget.controller.lastError != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    widget.controller.lastError!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                      fontSize: 12,
                    ),
                  ),
                ],
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: widget.controller.isBusy
                      ? null
                      : () async {
                          final ok = widget.linkExistingGuest
                              ? await widget.controller.linkGuestToEmail(
                                  email: _email.text,
                                  password: _password.text,
                                )
                              : (_signUpMode
                                  ? await widget.controller.signUpWithEmail(
                                      email: _email.text,
                                      password: _password.text,
                                    )
                                  : await widget.controller.signInWithEmail(
                                      email: _email.text,
                                      password: _password.text,
                                    ));
                          if (ok && context.mounted) {
                            Navigator.of(context).pop(true);
                          }
                        },
                  child: Text(
                    widget.linkExistingGuest
                        ? s.linkGuestButton
                        : (_signUpMode
                            ? s.createAccountButton
                            : s.signInButton),
                  ),
                ),
                if (!widget.linkExistingGuest) ...[
                  TextButton(
                    onPressed: () => setState(() => _signUpMode = !_signUpMode),
                    child: Text(
                      _signUpMode
                          ? s.switchToSignInLabel
                          : s.switchToSignUpLabel,
                    ),
                  ),
                  OutlinedButton(
                    onPressed: () async {
                      await widget.controller.signInAsGuest();
                      if (context.mounted) {
                        Navigator.of(context).pop(true);
                      }
                    },
                    child: Text(s.continueAsGuestButton),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class FirebaseAccountCard extends StatelessWidget {
  final SmartFirebaseAuthController controller;
  final FirebaseKitStrings strings;
  final FirestoreUserStore? userStore;
  final Future<void> Function()? onExtraLocalWipe;

  const FirebaseAccountCard({
    super.key,
    required this.controller,
    this.strings = const FirebaseKitStrings(),
    this.userStore,
    this.onExtraLocalWipe,
  });

  Future<void> _confirmDelete(BuildContext context) async {
    final scheme = Theme.of(context).colorScheme;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(strings.deleteDialogTitle),
        content: Text(strings.deleteDialogBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(strings.cancelLabel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: scheme.error,
              foregroundColor: scheme.onError,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(strings.confirmDeleteButton),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await controller.deleteAccountAndCloudData(
        userStore: userStore,
        extraLocalWipe: onExtraLocalWipe,
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(strings.accountDeletedToast)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final session = controller.session;
        final label = session == null
            ? strings.safeOfflineBanner
            : (session.isAnonymous
                ? strings.guestSessionLabel
                : (session.email ?? session.uid));

        return Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  label,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 12),
                if (session == null)
                  FilledButton.tonal(
                    onPressed: () => FirebaseAuthSheet.show(
                      context,
                      controller: controller,
                      strings: strings,
                    ),
                    child: Text(strings.signInButton),
                  )
                else
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      if (session.isAnonymous && controller.isConfigured)
                        FilledButton.tonal(
                          onPressed: () => FirebaseAuthSheet.show(
                            context,
                            controller: controller,
                            strings: strings,
                            linkExistingGuest: true,
                          ),
                          child: Text(strings.linkGuestButton),
                        ),
                      OutlinedButton(
                        onPressed: controller.signOut,
                        child: Text(strings.signOutButton),
                      ),
                      TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: scheme.error,
                        ),
                        onPressed: () => _confirmDelete(context),
                        child: Text(strings.deleteAccountButton),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
