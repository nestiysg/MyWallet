import 'dart:async';

import 'package:get/get.dart';

import '../widgets/custom_snackbar.dart' show SnackBarType;

/// A short status ("Item added successfully", a problem) for Nestiy to say.
class StatusMessage {
  StatusMessage(this.text, this.type);
  final String text;
  final SnackBarType type;
}

/// Status messages shown in place of the "Tip from Nestiy" card: for a few
/// seconds the tip card becomes the message, then goes back to the tip.
/// Screens without a tip card get the usual banner instead (customSnackBar).
class StatusService extends GetxService {
  final current = Rxn<StatusMessage>();

  // Tip cards on screen, by the route they're on.
  final _hosts = <Object, String?>{};
  Timer? _timer;

  void addHost(Object host, String? route) => _hosts[host] = route;
  void removeHost(Object host) => _hosts.remove(host);

  /// Whether a tip card is on the screen showing now.
  bool hasHostOn(String route) => _hosts.values.contains(route);

  void show(String text, SnackBarType type) {
    current.value = StatusMessage(text, type);
    _timer?.cancel();
    _timer = Timer(Duration(milliseconds: type == SnackBarType.error ? 5000 : 3500), clear);
  }

  void clear() {
    _timer?.cancel();
    current.value = null;
  }

  @override
  void onClose() {
    _timer?.cancel();
    super.onClose();
  }
}
