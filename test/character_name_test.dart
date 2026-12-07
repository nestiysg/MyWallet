// The character is called Nestiy everywhere people can see it (owner, Dec 2026):
// design names (Eggi, Fairy, Green, White) may only appear in code comments.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Text inside quotes in a Dart file (what can reach the screen), comments left out.
Iterable<String> _strings(String source) sync* {
  final noComments = source
      .replaceAll(RegExp(r'/\*.*?\*/', dotAll: true), '')
      .split('\n')
      .map((l) => l.replaceFirst(RegExp(r'(^|\s)//.*$'), ''))
      .join('\n');
  final quoted = RegExp(r"'(?:[^'\\]|\\.)*'" '|' r'"(?:[^"\\]|\\.)*"');
  for (final m in quoted.allMatches(noComments)) {
    yield m.group(0)!;
  }
}

void main() {
  test('no design name for the character, and no old app name, in the app text', () {
    final bad = RegExp(r'\b(Eggi|Fairy)\b|Nestiy App', caseSensitive: false);
    final found = <String>[];
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'))) {
      for (final s in _strings(f.readAsStringSync())) {
        // Asset paths may name the design folder.
        if (s.contains('assets/') || s.contains('brand/')) continue;
        if (bad.hasMatch(s)) found.add('${f.path}: $s');
      }
    }
    expect(found, isEmpty);
  });

  test('the app is called My Wallet on iPhone and Android', () {
    final plist = File('ios/Runner/Info.plist').readAsStringSync();
    expect(RegExp(r'<key>CFBundleDisplayName</key>\s*<string>My Wallet</string>').hasMatch(plist), isTrue);
    expect(File('android/app/src/main/AndroidManifest.xml').readAsStringSync(), contains('android:label="My Wallet"'));
  });
}
