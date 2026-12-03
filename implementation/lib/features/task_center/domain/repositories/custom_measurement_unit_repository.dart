// Pure contract for custom measurement unit operations. Implementations own
// storage/integrity; legacy contracts may remain unregistered.
//
import 'package:zamaan/features/task_center/domain/entities/custom_measurement_unit.dart';
import 'package:zamaan/shared/domain/repositories/base_repository.dart';

/// Contract for custom measurement unit storage/queries. Implementations enforce
/// ownership without leaking database rows.
abstract class CustomMeasurementUnitRepository
    extends BaseRepository<CustomMeasurementUnitEntity> {}
