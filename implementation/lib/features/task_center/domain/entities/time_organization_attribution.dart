import 'package:equatable/equatable.dart';

/// Stable organization identity and the title recorded with that identity.
typedef RecordedOrganization = ({String id, String title});

/// Organization membership captured with a time segment, or an explicit
/// revision of that attribution. An absent original is legacy/unknown.
final class TimeOrganizationAttribution extends Equatable {
  /// [revision] is zero for a recorded original. Positive revisions carry a
  /// user-supplied [reason] and the exact [capturedAt] correction instant.
  /// [project], [category], and [tags] hold captured identities and titles.
  TimeOrganizationAttribution({
    required this.revision,
    required this.capturedAt,
    required this.project,
    required this.category,
    required Iterable<RecordedOrganization> tags,
    this.reason,
  }) : tags = List.unmodifiable(tags);

  /// Append-only revision within the original time segment.
  final int revision;

  /// Instant at which membership was recorded or explicitly corrected.
  final DateTime capturedAt;

  /// Captured project, when assigned.
  final RecordedOrganization? project;

  /// Captured category, when assigned.
  final RecordedOrganization? category;

  /// Captured tags in stable identity order.
  final List<RecordedOrganization> tags;

  /// User-entered rationale for a correction.
  final String? reason;

  /// Compares the complete captured record, including correction provenance.
  @override
  List<Object?> get props => [
    revision,
    capturedAt,
    project,
    category,
    tags,
    reason,
  ];
}
