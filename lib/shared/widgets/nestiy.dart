import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../theme/app_theme.dart';
import '../services/status_service.dart';
import '../services/tips_service.dart';
import 'custom_snackbar.dart' show SnackBarType;

/// Poses of Nestiy as Eggi, the character My Wallet uses (official images,
/// brand/eggi: an egg-shaped white robot head with a screen face).
enum NestiyPose {
  front,
  hello,
  thinking,
  idea,
  celebrate,
  oops,
  sleeping,
  pointing,
  talking,
  wink,
  flying,
  working;

  String get asset => 'assets/nestiy/$name.webp';
}

/// Nestiy in a pose. [float] adds a gentle hover (off when the phone asks
/// for reduced motion).
class NestiyImage extends StatefulWidget {
  const NestiyImage(this.pose, {super.key, this.size = 120, this.float = false});

  final NestiyPose pose;
  final double size;
  final bool float;

  @override
  State<NestiyImage> createState() => _NestiyImageState();
}

class _NestiyImageState extends State<NestiyImage> with SingleTickerProviderStateMixin {
  AnimationController? _hover;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final animate = widget.float && !MediaQuery.of(context).disableAnimations;
    if (animate && _hover == null) {
      _hover = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..repeat(reverse: true);
    } else if (!animate && _hover != null) {
      _hover!.dispose();
      _hover = null;
    }
  }

  @override
  void dispose() {
    _hover?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final image = Image.asset(
      widget.pose.asset,
      width: widget.size,
      height: widget.size,
      fit: BoxFit.contain,
      gaplessPlayback: true,
      semanticLabel: 'Nestiy',
    );
    final hover = _hover;
    if (hover == null) return image;
    return AnimatedBuilder(
      animation: hover,
      builder: (context, child) => Transform.translate(
        offset: Offset(0, -6 * Curves.easeInOut.transform(hover.value)),
        child: child,
      ),
      child: image,
    );
  }
}

/// A friendly tip from Nestiy at the top of a screen. Closing it hides it
/// for good (Settings → "Show Nestiy's tips again" brings them back).
///
/// It is also where status messages appear ("Item added successfully", a
/// problem): for a moment the card becomes the message, then the tip again.
class NestiyTip extends StatefulWidget {
  const NestiyTip({
    super.key,
    required this.id,
    required this.message,
    this.title,
    this.pose = NestiyPose.idea,
    this.margin = const EdgeInsets.fromLTRB(16, 12, 16, 4),
    this.actionLabel,
    this.onAction,
  });

  final String id;
  final String? title;
  final String message;
  final NestiyPose pose;
  final EdgeInsetsGeometry margin;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  State<NestiyTip> createState() => _NestiyTipState();
}

class _NestiyTipState extends State<NestiyTip> {
  StatusService? get _status => Get.isRegistered<StatusService>() ? Get.find<StatusService>() : null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _status?.addHost(this, ModalRoute.of(context)?.settings.name);
  }

  @override
  void dispose() {
    _status?.removeHost(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tips = Get.find<TipsService>();
    final status = _status;
    return Obx(() {
      final message = status?.current.value;
      final Widget child;
      if (message != null) {
        child = _StatusCard(key: ObjectKey(message), message: message, onClose: status!.clear);
      } else if (!tips.isVisible(widget.id)) {
        child = const SizedBox(key: ValueKey('none'), width: double.infinity);
      } else {
        child = _tip(tips);
      }
      return AnimatedSize(
        duration: const Duration(milliseconds: 200),
        alignment: Alignment.topCenter,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: child is SizedBox ? child : Padding(key: child.key, padding: widget.margin, child: child),
        ),
      );
    });
  }

  Widget _tip(TipsService tips) {
    return Container(
      key: const ValueKey('tip'),
      decoration: BoxDecoration(
        color: AppTheme.soft(AppTheme.primaryColor, 0.10),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.primaryColor.withValues(alpha: 0.25)),
      ),
      padding: const EdgeInsets.fromLTRB(6, 8, 4, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          NestiyImage(widget.pose, size: 64),
          const SizedBox(width: 6),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.title ?? 'Tip from Nestiy',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppTheme.textColor),
                  ),
                  const SizedBox(height: 3),
                  Text(widget.message, style: TextStyle(fontSize: 13, height: 1.4, color: AppTheme.greyColor)),
                  if (widget.actionLabel != null && widget.onAction != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: GestureDetector(
                        onTap: widget.onAction,
                        child: Text(
                          widget.actionLabel!,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.primaryColor,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: 'Got it',
            visualDensity: VisualDensity.compact,
            icon: Icon(Icons.close_rounded, size: 18, color: AppTheme.greyTint1),
            onPressed: () => tips.dismiss(widget.id),
          ),
        ],
      ),
    );
  }
}

/// A status message in the tip card's place: Nestiy celebrating for success,
/// "oops" for a problem, talking for news.
class _StatusCard extends StatelessWidget {
  const _StatusCard({super.key, required this.message, required this.onClose});

  final StatusMessage message;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final (pose, title, accent, surface) = switch (message.type) {
      SnackBarType.success => (NestiyPose.celebrate, 'Done!', AppTheme.primaryColor, AppTheme.soft(AppTheme.primaryColor, 0.14)),
      SnackBarType.error => (NestiyPose.oops, 'Oops', AppTheme.dangerText, AppTheme.dangerSurface),
      SnackBarType.info => (NestiyPose.talking, 'Nestiy says', AppTheme.infoColor, AppTheme.soft(AppTheme.infoColor, 0.12)),
    };
    return Semantics(
      liveRegion: true,
      child: Container(
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: accent.withValues(alpha: 0.4)),
        ),
        padding: const EdgeInsets.fromLTRB(6, 8, 4, 10),
        child: Row(
          children: [
            NestiyImage(pose, size: 64),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: accent)),
                  const SizedBox(height: 3),
                  Text(
                    message.text,
                    style: TextStyle(fontSize: 14, height: 1.35, fontWeight: FontWeight.w600, color: AppTheme.textColor),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Close',
              visualDensity: VisualDensity.compact,
              icon: Icon(Icons.close_rounded, size: 18, color: AppTheme.greyTint1),
              onPressed: onClose,
            ),
          ],
        ),
      ),
    );
  }
}

/// Nestiy with a short message, for empty lists, loading and problems.
class NestiyMessage extends StatelessWidget {
  const NestiyMessage({
    super.key,
    required this.pose,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
    this.size = 140,
    this.loading = false,
  });

  final NestiyPose pose;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final double size;

  /// Shows a small progress bar under the message.
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            NestiyImage(pose, size: size, float: true),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppTheme.textColor),
            ),
            if (message != null) ...[
              const SizedBox(height: 6),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, height: 1.45, color: AppTheme.greyColor),
              ),
            ],
            if (loading) ...[
              const SizedBox(height: 18),
              SizedBox(
                width: 140,
                child: LinearProgressIndicator(
                  minHeight: 4,
                  borderRadius: BorderRadius.circular(4),
                  color: AppTheme.primaryColor,
                  backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.15),
                ),
              ),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 18),
              ElevatedButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}
