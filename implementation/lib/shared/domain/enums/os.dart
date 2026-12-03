import 'package:zamaan/core/utils/domain_text.dart';

enum OS {
  android,
  ios,
  web,
  windows,
  macos,
  linux,
  unknown;

  String get name => toString().split('.').last.toSentenceCase();
  static OS fromName(String value) => values.firstWhere(
    (os) => os.toString().split('.').last.toLowerCase() == value.toLowerCase(),
    orElse: () => OS.unknown,
  );
}
