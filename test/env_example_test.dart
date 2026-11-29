import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// O `.env.example` precisa listar exatamente o que o app lê: a API_URL (Dart)
// e cada chave que o Gradle exige com `envObrigatoria("NOME")`.
Set<String> _chavesDoExemplo() {
  return File('.env.example')
      .readAsLinesSync()
      .map((linha) => linha.trim())
      .where((linha) => linha.isNotEmpty && !linha.startsWith('#'))
      .map((linha) => linha.split('=').first)
      .toSet();
}

Set<String> _chavesDoGradle() {
  final gradle = File('android/app/build.gradle.kts').readAsStringSync();
  return RegExp(r'envObrigatoria\("([A-Z_]+)"\)')
      .allMatches(gradle)
      .map((m) => m.group(1)!)
      .toSet();
}

void main() {
  test('.env.example lista a API_URL e as chaves que o Gradle exige', () {
    final doGradle = _chavesDoGradle();

    expect(doGradle, isNotEmpty);
    expect(_chavesDoExemplo(), {'API_URL', ...doGradle});
  });

  test('.env.example não traz valores (nada com cara de chave)', () {
    final comValor = File('.env.example')
        .readAsLinesSync()
        .where((linha) => linha.contains('=') && !linha.startsWith('#'))
        .where((linha) => linha.split('=').skip(1).join('=').trim().isNotEmpty)
        .toList();

    expect(comValor, isEmpty);
  });
}
