import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../api/api_client.dart';
import '../../../api/shared_api.dart';
import '../../../routes/app_routes.dart';
import '../../../shared/services/data_change_service.dart';
import '../../../shared/widgets/custom_button.dart';
import '../../../shared/widgets/custom_snackbar.dart';
import '../../../shared/widgets/nestiy.dart';
import '../../../theme/app_theme.dart';
import '../models/shared_models.dart';

/// Joining a shared group with the 8-character code from an invitation
/// (or straight from its link). Shows whose group it is before joining.
class JoinGroupSheet extends StatefulWidget {
  const JoinGroupSheet({super.key, this.code});

  final String? code;

  static Future<void> show({String? code}) =>
      Get.bottomSheet<void>(JoinGroupSheet(code: code), isScrollControlled: true);

  @override
  State<JoinGroupSheet> createState() => _JoinGroupSheetState();
}

class _JoinGroupSheetState extends State<JoinGroupSheet> {
  final _api = SharedApi();
  late final _code = TextEditingController(text: widget.code ?? '');
  SharedInviteInfo? _info;
  String? _error;
  bool _busy = false;

  String get _clean => _code.text.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');

  @override
  void initState() {
    super.initState();
    if (_clean.length == 8) _check();
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    if (_clean.length != 8) {
      setState(() => _error = 'Enter the 8-character code from the invitation.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final info = await _api.inviteInfo(_clean);
      if (mounted) setState(() => _info = info);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _join() async {
    setState(() => _busy = true);
    try {
      final group = await _api.join(_clean);
      Get.back();
      customSnackBar(text: 'You joined "${group.name}".');
      Get.find<DataChangeService>().notifyDataChanged();
      Get.toNamed(Routes.financeItems(group.id, group.name));
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final info = _info;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          decoration: BoxDecoration(
            color: AppTheme.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const NestiyImage(NestiyPose.hello, size: 96),
              Text(
                'Join a shared group',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppTheme.textColor),
              ),
              const SizedBox(height: 4),
              Text(
                'Enter the code from your invitation.',
                style: TextStyle(fontSize: 13.5, color: AppTheme.greyColor),
              ),
              const SizedBox(height: 14),
              TextField(
                key: const ValueKey('join-code'),
                controller: _code,
                textCapitalization: TextCapitalization.characters,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: 3),
                decoration: const InputDecoration(hintText: 'ABCD-2345'),
                onChanged: (_) => setState(() => _info = null),
                onSubmitted: (_) => _check(),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(_error!, textAlign: TextAlign.center, style: TextStyle(fontSize: 13, color: AppTheme.dangerText)),
              ],
              if (info != null) ...[
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    children: [
                      Text(
                        info.groupName,
                        style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppTheme.textColor),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${info.ownerName}’s group · ${info.memberCount} ${info.memberCount == 1 ? 'person' : 'people'} · ${info.currency}',
                        style: TextStyle(fontSize: 13, color: AppTheme.greyColor),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 16),
              CustomButton(
                key: const ValueKey('join-button'),
                label: info == null ? 'Check code' : 'Join group',
                isLoading: _busy,
                onPressed: _busy ? null : (info == null ? _check : _join),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
