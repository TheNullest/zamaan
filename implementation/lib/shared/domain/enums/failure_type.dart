import 'package:zamaan/core/utils/domain_text.dart';

enum FailureType {
  validation,
  local,
  remote,
  authentication,
  unexpected;

  String get name => toString().split('.').last.toSentenceCase();
}
