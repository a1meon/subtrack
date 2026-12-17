// Offline CLI for signing and verifying reader rule JSON files with Ed25519
// (docs/architecture.md §3.3). Never commit a private key to the repository.
//
// Usage:
//   dart run tool/sign_rules.dart keygen --out /path/outside/repo/rule.key
//   dart run tool/sign_rules.dart sign rules/chatgpt.json --key /path/to/rule.key
//   dart run tool/sign_rules.dart verify rules/chatgpt.json --pubkey <base64>
//
// ignore_for_file: avoid_print
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:subtrack/reader/rule_verifier.dart';

import 'ed25519_signer.dart';

void main(List<String> args) {
  if (args.isEmpty) {
    _usage();
    exitCode = 2;
    return;
  }
  switch (args.first) {
    case 'keygen':
      _keygen(args.sublist(1));
    case 'sign':
      _sign(args.sublist(1));
    case 'verify':
      _verify(args.sublist(1));
    default:
      _usage();
      exitCode = 2;
  }
}

void _keygen(List<String> args) {
  final outPath = _option(args, '--out');
  if (outPath == null || outPath.isEmpty) {
    stderr.writeln('Missing --out <path-outside-repo>');
    exitCode = 2;
    return;
  }
  final rng = Random.secure();
  final seed = Uint8List.fromList(List.generate(32, (_) => rng.nextInt(256)));
  final pub = ed25519PublicKeyFromSeed(seed);
  File(outPath).writeAsStringSync('${base64Encode(seed)}\n');
  print('Private seed written to $outPath (keep outside git!).');
  print('RULE_PUBLIC_KEY=${base64Encode(pub)}');
}

void _sign(List<String> args) {
  if (args.isEmpty) {
    stderr.writeln('Missing rule JSON file path.');
    exitCode = 2;
    return;
  }
  final filePath = args.first;
  final keyPath = _option(args.sublist(1), '--key');
  if (keyPath == null || keyPath.isEmpty) {
    stderr.writeln('Missing --key <private-seed-file>');
    exitCode = 2;
    return;
  }
  final seed = Uint8List.fromList(
    base64Decode(File(keyPath).readAsStringSync().trim()),
  );
  final decoded = jsonDecode(File(filePath).readAsStringSync());
  if (decoded is! Map<String, Object?>) {
    stderr.writeln('$filePath must contain a JSON object.');
    exitCode = 2;
    return;
  }
  final signed = signRuleDocument(decoded, seed);
  const encoder = JsonEncoder.withIndent('  ');
  File(filePath).writeAsStringSync('${encoder.convert(signed)}\n');
  print('Signed $filePath');
}

void _verify(List<String> args) {
  if (args.isEmpty) {
    stderr.writeln('Missing rule JSON file path.');
    exitCode = 2;
    return;
  }
  final filePath = args.first;
  final pub = _option(args.sublist(1), '--pubkey');
  if (pub == null || pub.isEmpty) {
    stderr.writeln('Missing --pubkey <base64>');
    exitCode = 2;
    return;
  }
  final verifier = RuleVerifier(publicKeyBase64: pub);
  final result = verifier.verifyJsonString(
    File(filePath).readAsStringSync(),
    label: filePath,
  );
  if (result.isValid) {
    print('OK: $filePath');
  } else {
    stderr.writeln('FAILED: $result');
    exitCode = 1;
  }
}

String? _option(List<String> args, String flag) {
  final i = args.indexOf(flag);
  if (i == -1 || i + 1 >= args.length) return null;
  return args[i + 1];
}

void _usage() {
  stderr.writeln(
    'Usage:\n'
    '  dart run tool/sign_rules.dart keygen --out <private-key-path>\n'
    '  dart run tool/sign_rules.dart sign <rule.json> --key <private-key-path>\n'
    '  dart run tool/sign_rules.dart verify <rule.json> --pubkey <base64>',
  );
}
