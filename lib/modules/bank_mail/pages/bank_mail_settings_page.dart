import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../shared/widgets/custom_app_bar.dart';
import '../../../shared/widgets/custom_button.dart';
import '../../../shared/widgets/custom_snackbar.dart';
import '../../../shared/widgets/custom_textfield.dart';
import '../../../theme/app_theme.dart';
import '../services/bank_mail_service.dart';

/// Settings → Bank email alerts: which inbox to read, its app password,
/// and which addresses the bank alerts come from.
class BankMailSettingsPage extends StatefulWidget {
  const BankMailSettingsPage({super.key});

  @override
  State<BankMailSettingsPage> createState() => _BankMailSettingsPageState();
}

class _BankMailSettingsPageState extends State<BankMailSettingsPage> {
  final _service = Get.find<BankMailService>();
  late final _email = TextEditingController(text: _service.email.value);
  late final _host = TextEditingController(text: _service.host.value);
  final _password = TextEditingController();
  final _sender = TextEditingController();
  late bool _on = _service.enabled.value;
  late final List<String> _senders = [..._service.senders];
  bool _hostEdited = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _hostEdited = _service.host.value.isNotEmpty &&
        _service.host.value != BankMailService.suggestHost(_service.email.value);
    _email.addListener(() {
      if (!_hostEdited) _host.text = BankMailService.suggestHost(_email.text);
    });
    // A server typed by hand isn't replaced by the suggestion any more.
    _host.addListener(() {
      if (_host.text != BankMailService.suggestHost(_email.text)) _hostEdited = true;
    });
  }

  @override
  void dispose() {
    _email.dispose();
    _host.dispose();
    _password.dispose();
    _sender.dispose();
    super.dispose();
  }

  void _addSender() {
    final s = _sender.text.trim().toLowerCase();
    if (s.isEmpty) return;
    if (!s.contains('.')) {
      customSnackBar(text: 'Enter an address like alerts@yourbank.com or a domain like yourbank.com.', type: SnackBarType.error);
      return;
    }
    setState(() {
      if (!_senders.contains(s)) _senders.add(s);
      _sender.clear();
    });
  }

  Future<void> _save({bool test = false}) async {
    final email = _email.text.trim();
    if (_on || test) {
      String? problem;
      if (!email.contains('@')) problem = 'Enter your email address.';
      if (_host.text.trim().isEmpty) problem ??= 'Enter your email server.';
      if (_password.text.isEmpty && !_service.hasPassword.value) problem ??= 'Enter the app password.';
      if (_senders.isEmpty) problem ??= 'Add at least one bank address.';
      if (problem != null) {
        customSnackBar(text: problem, type: SnackBarType.error);
        return;
      }
    }
    setState(() => _saving = true);
    await _service.save(
      on: _on,
      emailAddress: email,
      imapHost: _host.text,
      bankSenders: _senders,
      password: _password.text,
    );
    _password.clear();
    if (test || _on) {
      final found = await _service.check(force: true);
      if (!mounted) return;
      setState(() => _saving = false);
      if (found == null) {
        customSnackBar(text: _service.lastError.value ?? 'Couldn’t check your email.', type: SnackBarType.error);
      } else {
        customSnackBar(
          text: found == 0
              ? 'Connected. No new bank transactions.'
              : 'Connected. $found new bank transaction${found == 1 ? '' : 's'} in Automatic Transactions.',
        );
      }
    } else {
      setState(() => _saving = false);
      customSnackBar(text: 'Saved.');
    }
  }

  Future<void> _disconnect() async {
    await _service.disconnect();
    setState(() => _on = false);
    customSnackBar(text: 'Email password removed from this phone.');
  }

  @override
  Widget build(BuildContext context) {
    final heading = TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.greyColor, letterSpacing: 0.3);
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: AppTheme.backgroundColor,
        appBar: CustomAppBar(
          leadingIcon: Icons.arrow_back,
          title: 'Bank email alerts',
          leadingOnTap: () => Get.back(),
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _Card(
              child: Row(
                children: [
                  Icon(Icons.mark_email_unread_outlined, color: AppTheme.primaryColor),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Read my bank alert emails',
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.textColor),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'New transactions wait in Automatic Transactions on Home for you to check.',
                          style: TextStyle(fontSize: 12, color: AppTheme.greyColor),
                        ),
                      ],
                    ),
                  ),
                  Switch.adaptive(
                    value: _on,
                    activeTrackColor: AppTheme.primaryColor,
                    onChanged: (v) => setState(() => _on = v),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text('YOUR EMAIL', style: heading),
            const SizedBox(height: 8),
            _Card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CustomTextField(
                    controller: _email,
                    label: 'Email address',
                    hint: 'you@gmail.com',
                    keyboardType: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 12),
                  Obx(
                    () => CustomTextField(
                      controller: _password,
                      label: 'App password',
                      hint: _service.hasPassword.value ? 'Saved on this phone · type to change' : 'From your email account’s security settings',
                      obscureText: true,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Gmail: Google Account → Security → 2-Step Verification → App passwords. '
                    'Yahoo and iCloud have app passwords too. Use an app password, not your normal password.',
                    style: TextStyle(fontSize: 12, color: AppTheme.greyColor, height: 1.35),
                  ),
                  const SizedBox(height: 12),
                  CustomTextField(
                    controller: _host,
                    label: 'Email server (IMAP)',
                    hint: 'imap.gmail.com',
                    keyboardType: TextInputType.url,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text('BANK ALERT ADDRESSES', style: heading),
            const SizedBox(height: 8),
            _Card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Only emails from these addresses are read. Add the address your bank’s alerts come '
                    'from, or just its domain (e.g. dbs.com) for all of them.',
                    style: TextStyle(fontSize: 12, color: AppTheme.greyColor, height: 1.35),
                  ),
                  const SizedBox(height: 12),
                  if (_senders.isNotEmpty)
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final s in _senders)
                          InputChip(
                            label: Text(s, style: TextStyle(fontSize: 13, color: AppTheme.textColor)),
                            avatar: Icon(Icons.account_balance_outlined, size: 16, color: AppTheme.primaryColor),
                            backgroundColor: AppTheme.backgroundColor,
                            side: BorderSide(color: AppTheme.dividerColor),
                            shape: const StadiumBorder(),
                            onDeleted: () => setState(() => _senders.remove(s)),
                          ),
                      ],
                    ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: CustomTextField(
                          controller: _sender,
                          hint: 'alerts@yourbank.com',
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.done,
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 90,
                        child: CustomButton(
                          label: 'Add',
                          height: 48,
                          variant: ButtonVariant.secondary,
                          padding: EdgeInsets.zero,
                          onPressed: _addSender,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.lock_outline_rounded, size: 16, color: AppTheme.greyColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Your email password stays in this phone’s keychain and is never sent to Nestiy. '
                    'My Wallet checks when you open it, reads only the addresses above, and doesn’t '
                    'mark anything as read.',
                    style: TextStyle(fontSize: 12, color: AppTheme.greyColor, height: 1.35),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            CustomButton(
              label: _on ? 'Save and check now' : 'Save',
              isLoading: _saving,
              prefixIcon: Icon(_on ? Icons.sync_rounded : Icons.check_rounded),
              onPressed: _save,
            ),
            const SizedBox(height: 10),
            if (!_on)
              CustomButton(
                label: 'Test connection',
                variant: ButtonVariant.secondary,
                height: 50,
                isDisabled: _saving,
                onPressed: () => _save(test: true),
              ),
            Obx(
              () => _service.hasPassword.value
                  ? Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: CustomButton(
                        label: 'Remove email password',
                        variant: ButtonVariant.text,
                        height: 44,
                        foregroundColor: AppTheme.dangerText,
                        onPressed: _disconnect,
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.dividerColor.withValues(alpha: 0.6)),
      ),
      child: child,
    );
  }
}
