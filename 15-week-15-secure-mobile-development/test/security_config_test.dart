import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('AndroidManifest menonaktifkan backup dan cleartext', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();

    expect(manifest, contains('android:allowBackup="false"'));
    expect(manifest, contains('android:usesCleartextTraffic="false"'));
    expect(
      manifest,
      contains('android:networkSecurityConfig="@xml/network_security_config"'),
    );
    expect(manifest, contains('android.permission.INTERNET'));
    expect(manifest, isNot(contains('android:debuggable="true"')));
  });

  test('network security config menolak cleartext', () {
    final config = File(
      'android/app/src/main/res/xml/network_security_config.xml',
    ).readAsStringSync();

    expect(config, contains('cleartextTrafficPermitted="false"'));
    expect(config, contains('<certificates src="system" />'));
  });

  test('tidak ada pola API key/private key di lib', () {
    final pattern = RegExp(
      r'AIza[0-9A-Za-z\-_]{10,}|BEGIN (RSA |EC )?PRIVATE KEY',
    );

    final dartFiles = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'));

    for (final file in dartFiles) {
      expect(
        pattern.hasMatch(file.readAsStringSync()),
        isFalse,
        reason: 'Pola secret ditemukan di ${file.path}',
      );
    }
  });
}
