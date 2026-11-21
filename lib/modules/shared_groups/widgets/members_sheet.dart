import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';

import '../../../api/api_client.dart';
import '../../../api/shared_api.dart';
import '../../../shared/widgets/custom_button.dart';
import '../../../shared/widgets/custom_snackbar.dart';
import '../../../theme/app_theme.dart';
import '../../auth/services/auth_service.dart';
import '../../finance/models/finance_group_model.dart';
import '../models/shared_models.dart';

enum MembersSheetResult { left }

/// A shared group's people: invite more (shared through WhatsApp, Messages,
/// email or any app on the phone), emails about new transactions, and
/// leaving, or for the owner removing someone and editing the group.
class MembersSheet extends StatefulWidget {
  const MembersSheet({super.key, required this.details, required this.onChanged, this.onEditGroup});

  final SharedGroupDetails details;
  final void Function(SharedGroupDetails details) onChanged;
  final VoidCallback? onEditGroup;

  static Future<MembersSheetResult?> show(
    SharedGroupDetails details, {
    required void Function(SharedGroupDetails details) onChanged,
    VoidCallback? onEditGroup,
  }) => Get.bottomSheet<MembersSheetResult>(
    MembersSheet(details: details, onChanged: onChanged, onEditGroup: onEditGroup),
    isScrollControlled: true,
  );

  @override
  State<MembersSheet> createState() => _MembersSheetState();
}

class _MembersSheetState extends State<MembersSheet> {
  final _api = SharedApi();
  late SharedGroupDetails _details = widget.details;
  SharedInvite? _invite;
  bool _busy = false;

  int get _myId => Get.find<AuthService>().user.value?.id ?? 0;
  bool get _isOwner => _details.group.isOwner;

  void _apply(SharedGroupDetails d) {
    setState(() => _details = d);
    widget.onChanged(d);
  }

  Future<void> _run(Future<void> Function() job) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await job();
    } on ApiException catch (e) {
      customSnackBar(text: e.message, type: SnackBarType.error);
    } catch (_) {
      customSnackBar(text: 'Something went wrong. Please try again.', type: SnackBarType.error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  final _inviteKey = GlobalKey();

  Future<void> _share() => _run(() async {
    final invite = _invite ?? await _api.invite(_details.group.id);
    setState(() => _invite = invite);
    // iOS 26 (and iPad) open the share sheet from a place on screen: the Invite button.
    final box = _inviteKey.currentContext?.findRenderObject() as RenderBox?;
    final origin = box != null && box.hasSize && box.size.width > 0
        ? box.localToGlobal(Offset.zero) & box.size
        : null;
    try {
      await SharePlus.instance.share(ShareParams(
        text: invite.message,
        subject: 'Join "${_details.group.name}" on My Wallet',
        sharePositionOrigin: origin,
      ));
    } catch (_) {
      // The share sheet didn't open: the invitation is copied to paste in any chat instead.
      await Clipboard.setData(ClipboardData(text: invite.message));
      customSnackBar(text: 'Invitation copied. Paste it in WhatsApp, Telegram or any chat.');
    }
  });

  Future<void> _setEmail(bool on) => _run(() async {
    final group = await _api.setEmailNotify(_details.group.id, on);
    _apply(SharedGroupDetails(group: group, people: _details.people, settleUp: _details.settleUp));
  });

  Future<bool> _confirm(String title, String message, String action) async =>
      await Get.dialog<bool>(
        AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(onPressed: () => Get.back(result: false), child: const Text('Cancel')),
            TextButton(
              onPressed: () => Get.back(result: true),
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: Text(action),
            ),
          ],
        ),
      ) ==
      true;

  Future<void> _remove(GroupMember m) async {
    if (!await _confirm('Remove ${m.name}?', '${m.name} will no longer see this group. What they paid stays in its history.', 'Remove')) return;
    await _run(() async => _apply(await _api.remove(_details.group.id, m.id)));
  }

  Future<void> _leave() async {
    if (!await _confirm('Leave "${_details.group.name}"?', 'It will no longer be in your groups. Settle up before you leave.', 'Leave')) return;
    await _run(() async {
      await _api.leave(_details.group.id);
      Get.back(result: MembersSheetResult.left);
      customSnackBar(text: 'You left "${_details.group.name}".');
    });
  }

  @override
  Widget build(BuildContext context) {
    final group = _details.group;
    return SafeArea(
      child: Container(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.85),
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
        decoration: BoxDecoration(
          color: AppTheme.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        // The list tiles paint their ink on this.
        child: Material(
          type: MaterialType.transparency,
          child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(group.name, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppTheme.textColor)),
              Text(
                '${group.members.length} ${group.members.length == 1 ? 'person' : 'people'} · ${group.currency}',
                style: TextStyle(fontSize: 13, color: AppTheme.greyColor),
              ),
              const SizedBox(height: 14),
              CustomButton(
                key: _inviteKey,
                label: 'Invite people',
                prefixIcon: const Icon(Icons.ios_share_rounded),
                isLoading: _busy && _invite == null,
                onPressed: _share,
              ),
              if (_invite != null) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Code ${_invite!.prettyCode} · works for 7 days',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.textColor),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: _invite!.prettyCode));
                        customSnackBar(text: 'Code copied.');
                      },
                      icon: const Icon(Icons.copy_rounded, size: 16),
                      label: const Text('Copy'),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 14),
              for (final m in group.members)
                ListTile(
                  key: ValueKey('member-${m.id}'),
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  leading: CircleAvatar(
                    radius: 18,
                    backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.16),
                    child: Text(
                      m.name.isEmpty ? '?' : m.name.characters.first.toUpperCase(),
                      style: const TextStyle(fontWeight: FontWeight.w800, color: AppTheme.primaryColor),
                    ),
                  ),
                  title: Text(
                    m.id == _myId ? '${m.name} (you)' : m.name,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppTheme.textColor),
                  ),
                  subtitle: m.isOwner ? Text('Owner', style: TextStyle(fontSize: 12, color: AppTheme.greyColor)) : null,
                  trailing: _isOwner && m.id != _myId
                      ? IconButton(
                          tooltip: 'Remove ${m.name}',
                          icon: Icon(Icons.person_remove_alt_1_outlined, color: AppTheme.greyColor),
                          onPressed: _busy ? null : () => _remove(m),
                        )
                      : null,
                ),
              const Divider(height: 24),
              SwitchListTile.adaptive(
                key: const ValueKey('email-switch'),
                contentPadding: EdgeInsets.zero,
                value: group.emailNotify,
                activeTrackColor: AppTheme.primaryColor,
                onChanged: _busy ? null : _setEmail,
                title: Text('Email me about new transactions', style: TextStyle(fontSize: 14, color: AppTheme.textColor)),
                subtitle: Text(
                  'My Wallet also tells you when you open it.',
                  style: TextStyle(fontSize: 12, color: AppTheme.greyColor),
                ),
              ),
              const SizedBox(height: 8),
              if (_isOwner && widget.onEditGroup != null)
                CustomButton(
                  label: 'Edit group',
                  variant: ButtonVariant.secondary,
                  prefixIcon: const Icon(Icons.edit_outlined),
                  onPressed: () {
                    Get.back();
                    widget.onEditGroup!();
                  },
                )
              else if (!_isOwner)
                CustomButton(
                  key: const ValueKey('leave-button'),
                  label: 'Leave group',
                  variant: ButtonVariant.secondary,
                  foregroundColor: Colors.red,
                  borderColor: Colors.red.withValues(alpha: 0.5),
                  prefixIcon: const Icon(Icons.logout_rounded),
                  onPressed: _busy ? null : _leave,
                ),
            ],
          ),
          ),
        ),
      ),
    );
  }
}
