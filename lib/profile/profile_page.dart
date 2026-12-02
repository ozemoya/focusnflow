import 'dart:async';

import 'package:flutter/material.dart';

import '../auth/account_service.dart';
import 'profile_store.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({
    super.key,
    required this.account,
    required this.session,
    required this.store,
  });
  final Account account;
  final SessionService session;
  final ProfileStore store;
  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final name = TextEditingController();
  final form = GlobalKey<FormState>();
  StreamSubscription<Account?>? subscription;
  bool available = false,
      loading = false,
      loaded = false,
      saving = false,
      reminders = false;
  String? error, status;

  @override
  void initState() {
    super.initState();
    subscription = widget.session.watchAccount().listen(
      (account) {
        if (!mounted) return;
        setState(() {
          available = account?.uid == widget.account.uid;
          if (!available) {
            name.clear();
            reminders = false;
            loaded = false;
            status = null;
          }
        });
        if (available && !loaded && !loading) load();
      },
      onError: (Object _) {
        if (!mounted) return;
        setState(() {
          available = false;
          loaded = false;
          name.clear();
          status = null;
        });
      },
    );
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final profile = await widget.store.read(widget.account.uid);
      if (!mounted || !available) return;
      setState(() {
        name.text = profile?.displayName ?? '';
        reminders = profile?.reminders ?? false;
        loaded = true;
      });
    } catch (_) {
      if (mounted && available) {
        setState(() => error = 'Could not load your profile. Try again.');
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> save() async {
    if (!available || !loaded || saving || !form.currentState!.validate()) {
      return;
    }
    setState(() {
      saving = true;
      status = null;
    });
    try {
      await widget.store.save(
        widget.account.uid,
        StudyProfile(name.text.trim(), reminders),
      );
      if (mounted && available) setState(() => status = 'Profile saved.');
    } catch (_) {
      if (mounted && available) {
        setState(
          () => status = 'Could not save your profile. Check your connection and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  void dispose() {
    subscription?.cancel();
    name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('My study profile')),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            if (!available)
              const Text('Sign in to edit your profile.')
            else if (loading)
              const Text('Loading your profile…')
            else if (error != null) ...[
              Text(error!),
              TextButton(onPressed: load, child: const Text('Retry loading')),
            ] else if (loaded)
              Form(
                key: form,
                child: Column(
                  children: [
                    TextFormField(
                      key: const Key('profile-name'),
                      controller: name,
                      enabled: !saving,
                      maxLength: 80,
                      decoration: const InputDecoration(
                        labelText: 'Display name',
                      ),
                      validator: validateDisplayName,
                    ),
                    SwitchListTile(
                      title: const Text('Study reminders'),
                      subtitle: const Text(
                        'Saved preference only. Notifications are not connected yet.',
                      ),
                      value: reminders,
                      onChanged: saving
                          ? null
                          : (value) => setState(() => reminders = value),
                    ),
                    FilledButton(
                      onPressed: saving ? null : save,
                      child: Text(saving ? 'Saving…' : 'Save profile'),
                    ),
                    if (status != null)
                      Semantics(liveRegion: true, child: Text(status!)),
                  ],
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
