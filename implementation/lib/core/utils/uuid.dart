// Shared uuid utilities limited to the explicit operations below; no remote or persistence
// workflow is implied.
//
import 'package:uuid/uuid.dart';

/// Checks UUID syntax, not ownership or authorization.
bool isValidUUID(String uuid) => Uuid.isValidUUID(fromString: uuid);

/// Generates a new random local UUID v4; not an authentication credential.
String get uuidGenerator => const Uuid().v4();
