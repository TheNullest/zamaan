// Pure scheduled occurrence value with the validation/equality implemented here. Legacy
// scheduling/activity values remain drafts, not an implemented recurrence engine.
//
import 'package:zamaan/shared/domain/entities/base_owned_entity.dart';
import 'package:zamaan/shared/domain/enums/enums.dart';

/// Legacy occurrence draft retained for compatibility with earlier schedule types.
///
/// This is not the production occurrence persistence model; the current repository
/// uses ScheduleOccurrence and immutable rule revisions. It carries planned
/// windows/status metadata but does not expand recurrence, validate named zones
/// or enforce percentage/sequence/window invariants. Those missing checks are
/// recorded for a separate implementation task.
class ScheduledOccurrenceEntity extends BaseOwnedEntity {
  //========================
  // Constructors
  //========================

  /// Base constructor for fully initialized entity.
  ///
  /// [id]: Stable identity retained across edits and rehydration.
  /// [userId]: Stable local-profile owner, independent of remote authentication.
  /// [createdAt]: Creation instant preserved across edits.
  /// [taskId]: Stable task/parent identity; one subtask has one parent.
  /// [description]: Descriptive text; shared entity validation limits it to 500 characters.
  /// [updatedAt]: Recorded modification instant, or null until updated.
  /// [order]: Optional user sort position; identity remains the relationship key.
  ScheduledOccurrenceEntity({
    required super.id,
    required super.userId,
    required super.createdAt,
    required this.taskId,
    required this.startDateTime,
    required this.endDateTime,
    required this.schedulerId,
    required this.schedulerType,
    required this.occurrenceStatus,
    required this.sequenceNumber,
    required this.timeMode,
    super.description, // Multi-purpose: exceptions, notes, cancellation reasons
    super.updatedAt,
    super.order,
    this.successPercentage = 0,
    this.timezone = 'UTC',
  });

  /// Named constructor for creating a new entity.
  ///
  /// Automatically generates `id` and `createdAt` in the domain layer.
  ///
  /// [userId]: Stable local-profile owner, independent of remote authentication.
  /// [taskId]: Stable task/parent identity; one subtask has one parent.
  /// [description]: Descriptive text; shared entity validation limits it to 500 characters.
  /// [order]: Optional user sort position; identity remains the relationship key.
  ScheduledOccurrenceEntity.create({
    required super.userId,
    required this.taskId,
    required this.startDateTime,
    required this.endDateTime,
    required this.schedulerId,
    required this.schedulerType,
    required this.occurrenceStatus,
    required this.sequenceNumber,
    required this.timeMode,
    super.description,
    super.order,
    this.successPercentage = 0,
    this.timezone = 'UTC',
  }) : super.create();

  /// Named constructor for updating an existing entity.
  ///
  /// Requires all fields explicitly, including `id` and `createdAt`.
  /// Does not include `updatedAt`.
  ///
  /// [id]: Stable identity retained across edits and rehydration.
  /// [userId]: Stable local-profile owner, independent of remote authentication.
  /// [createdAt]: Creation instant preserved across edits.
  /// [taskId]: Stable task/parent identity; one subtask has one parent.
  /// [description]: Descriptive text; shared entity validation limits it to 500 characters.
  /// [order]: Optional user sort position; identity remains the relationship key.
  ScheduledOccurrenceEntity.update({
    required super.id,
    required super.userId,
    required super.createdAt,
    required this.taskId,
    required this.startDateTime,
    required this.endDateTime,
    required this.schedulerId,
    required this.schedulerType,
    required this.occurrenceStatus,
    required this.sequenceNumber,
    required this.timeMode,
    super.description,
    super.order,
    this.successPercentage = 0,
    this.timezone = 'UTC',
  }) : super.update();

  //========================
  // Factories
  //========================

  /// Factory to create the entity from input data.
  ///
  /// Simplifies initialization for UI or service layers.
  ///
  /// [userId]: Stable local-profile owner, independent of remote authentication.
  /// [taskId]: Stable task/parent identity; one subtask has one parent.
  /// [description]: Descriptive text; shared entity validation limits it to 500 characters.
  /// [order]: Optional user sort position; identity remains the relationship key.
  factory ScheduledOccurrenceEntity.createFromData({
    required String userId,
    required String taskId,
    required DateTime startDateTime,
    required DateTime endDateTime,
    required String schedulerId,
    required ScheduleType schedulerType,
    required OccurrenceStatus occurrenceStatus,
    required int sequenceNumber,
    required ScheduledTimeMode timeMode,
    String? description,
    int successPercentage = 0,
    String timezone = 'UTC',
    int? order,
  }) => ScheduledOccurrenceEntity.create(
    userId: userId,
    taskId: taskId,
    startDateTime: startDateTime,
    endDateTime: endDateTime,
    schedulerId: schedulerId,
    schedulerType: schedulerType,
    occurrenceStatus: occurrenceStatus,
    sequenceNumber: sequenceNumber,
    timeMode: timeMode,
    description: description,
    successPercentage: successPercentage,
    timezone: timezone,
    order: order,
  );

  /// Factory to create an updated ScheduledOccurrenceEntity from input data.
  ///
  /// [id]: Stable identity retained across edits and rehydration.
  /// [userId]: Stable local-profile owner, independent of remote authentication.
  /// [createdAt]: Creation instant preserved across edits.
  /// [taskId]: Stable task/parent identity; one subtask has one parent.
  /// [description]: Descriptive text; shared entity validation limits it to 500 characters.
  /// [order]: Optional user sort position; identity remains the relationship key.
  factory ScheduledOccurrenceEntity.updateFromData({
    required String id,
    required String userId,
    required DateTime createdAt,
    required String taskId,
    required DateTime startDateTime,
    required DateTime endDateTime,
    required String schedulerId,
    required ScheduleType schedulerType,
    required OccurrenceStatus occurrenceStatus,
    required int sequenceNumber,
    required ScheduledTimeMode timeMode,
    String? description,
    int successPercentage = 0,
    String timezone = 'UTC',
    int? order,
  }) => ScheduledOccurrenceEntity.update(
    id: id,
    userId: userId,
    createdAt: createdAt,
    taskId: taskId,
    startDateTime: startDateTime,
    endDateTime: endDateTime,
    schedulerId: schedulerId,
    schedulerType: schedulerType,
    occurrenceStatus: occurrenceStatus,
    sequenceNumber: sequenceNumber,
    timeMode: timeMode,
    description: description,
    successPercentage: successPercentage,
    timezone: timezone,
    order: order,
  );

  /// The exact date and time when this scheduled occurrence is scheduled to begin.
  ///
  /// Used in conjunction with [timezone] to determine the actual local time
  /// of the occurrence. This represents the intended start time before any
  /// actual execution or rescheduling.

  final DateTime startDateTime;

  /// The exact date and time when this scheduled occurrence is scheduled to end.
  ///
  /// Must always occur after [startDateTime]. Defines the scheduled duration
  /// window for task completion. Used to detect overdue or missed occurrences.

  final DateTime endDateTime;

  /// Unique identifier of the scheduler entity that generated this occurrence.
  ///
  /// References the specific scheduling rule or pattern (recurring, one-time, etc.)
  /// that was used to create this occurrence instance.

  final String schedulerId;

  /// Categorizes the type of scheduler that generated this occurrence.
  ///
  /// Differentiates between various scheduling strategies (recurring, interval-based,
  /// calendar-based, etc.) for proper business logic routing.

  final ScheduleType schedulerType;

  /// Current execution state within the occurrence lifecycle.
  ///
  /// Tracks progress from scheduled → in-progress → completed/failed/cancelled.
  /// Use business logic methods like `markAsCompleted()` for state transitions
  /// rather than direct assignment.

  final OccurrenceStatus occurrenceStatus;

  /// Positional index within a series of related occurrences.
  ///
  /// For recurring tasks, this indicates the instance number (1st, 2nd, 3rd, etc.)
  /// within the sequence. Enables proper ordering and gap detection in series.

  final int sequenceNumber;

  /// Quantitative measure of completion progress for this occurrence.
  ///
  /// Ranges from 0 (not started) to 100 (fully completed). Provides granular
  /// progress tracking beyond binary completion states. Automatically clamped
  /// to valid range during construction and updates.

  final int successPercentage;

  /// IANA timezone identifier for proper temporal calculation and display.
  ///
  /// Ensures scheduled times are correctly interpreted across different
  /// geographic regions. Defaults to 'UTC' for system-agnostic scheduling.

  final String timezone;

  /// Reference to the parent task entity that this occurrence instantiates.
  ///
  /// Links this specific scheduled instance back to the overarching task
  /// definition and metadata.

  final String taskId;

  /// Defines how the scheduled time is interpreted and applied within the system.
  ///
  /// The [timeMode] determines whether the scheduled occurrence adheres to
  /// **specific date–time bounds** or operates in a **flexible, time-agnostic** mode.
  /// This allows the scheduler to distinguish between:
  ///
  /// - **Exact time scheduling:** The occurrence has a defined [startDateTime] and [endDateTime].
  /// - **All-day or anytime scheduling:** The occurrence is not bound to fixed times and
  ///   can be executed at any point during the day.
  ///
  /// This field enhances scheduling flexibility and supports scenarios where
  /// time precision is either essential (e.g., meetings) or irrelevant (e.g., open tasks).
  ///
  /// Common use cases:
  /// - [ScheduledTimeMode.fixed] → used for tightly scheduled events or reminders.
  /// - [ScheduledTimeMode.flexible] → used for flexible, user-driven execution tasks.
  ///
  /// Stored for each occurrence to ensure consistent behavior across recurrence generations
  /// and user time zone adjustments.

  final ScheduledTimeMode timeMode;

  /// Creates an immutable copy of this instance with selective field updates.
  ///
  /// Follows the copy-on-write pattern to maintain immutability while allowing
  /// controlled modifications. Copying does not add interval/percentage validation.
  ///
  /// **Example:**
  /// ```dart
  /// final updated = occurrence.copyWith(
  ///   occurrenceStatus: OccurrenceStatus.completed,
  ///   successPercentage: 100,
  ///   updatedAt: DateTime.now().toUtc(),
  /// );
  /// ```
  ScheduledOccurrenceEntity copyWith({
    String? id,
    String? userId,
    String? taskId,
    DateTime? createdAt,
    String? description,
    DateTime? updatedAt,
    DateTime? startDateTime,
    DateTime? endDateTime,
    String? schedulerId,
    ScheduleType? schedulerType,
    OccurrenceStatus? occurrenceStatus,
    ScheduledTimeMode? timeMode,
    int? sequenceNumber,
    int? successPercentage,
    String? timezone,
    int? order,
  }) {
    return ScheduledOccurrenceEntity(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      createdAt: createdAt ?? this.createdAt,
      description: description ?? this.description,
      updatedAt: updatedAt ?? this.updatedAt,
      startDateTime: startDateTime ?? this.startDateTime,
      endDateTime: endDateTime ?? this.endDateTime,
      schedulerId: schedulerId ?? this.schedulerId,
      schedulerType: schedulerType ?? this.schedulerType,
      occurrenceStatus: occurrenceStatus ?? this.occurrenceStatus,
      sequenceNumber: sequenceNumber ?? this.sequenceNumber,
      successPercentage: successPercentage ?? this.successPercentage,
      timeMode: timeMode ?? this.timeMode,
      timezone: timezone ?? this.timezone,
      taskId: taskId ?? this.taskId,
      order: order ?? this.order,
    );
  }

  /// Defines the equality comparison fields for value-based comparison.
  ///
  /// Used by `Equatable` to determine instance equality. Includes all fields
  /// from both base and derived classes to ensure comprehensive comparison.
  @override
  List<Object?> get props => [
    ...super.props,
    startDateTime,
    endDateTime,
    schedulerId,
    schedulerType,
    sequenceNumber,
    successPercentage,
    timezone,
    occurrenceStatus,
    taskId,
    timeMode,
  ];
}
