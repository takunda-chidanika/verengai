import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:verengai/core/constants.dart';

void main() {
  test('the About screen shows the version being built', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final version = RegExp(r'^version:\s*([^\s+]+)', multiLine: true).firstMatch(pubspec)!.group(1);
    expect(Verengai.version, version);
  });
}
