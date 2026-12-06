part of 'calendar_view.dart';

/// Opens a read-only organization picker. Choices are scoped to the opening
/// profile and applied together, so three draft selections cause one refresh.
Future<void> _openFilters(
  BuildContext context,
  CalendarNavigation nav,
  OrganizationCubit Function() create,
) async {
  final owner = nav.owner;
  final result = await showModalBottomSheet<CalendarFilters>(
    context: context,
    isScrollControlled: true,
    builder: (context) => BlocProvider(
      create: (_) => create(),
      child: ListenableBuilder(
        listenable: nav,
        builder: (context, _) => nav.owner == owner && nav.advanced
            ? _FilterForm(initial: nav.filters)
            : const SafeArea(child: Text('Selection changed. Close filters.')),
      ),
    ),
  );
  if (context.mounted && owner == nav.owner && nav.advanced && result != null) {
    nav.filter(result);
  }
}

/// Owns only the uncommitted filter draft; organization names remain observed.
class _FilterForm extends StatefulWidget {
  /// Starts with the effective restrictions for this owner.
  const _FilterForm({required this.initial});

  /// Currently applied keys; null means unrestricted for that dimension.
  final CalendarFilters initial;

  /// Creates the transient draft for this sheet.
  @override
  State<_FilterForm> createState() => _FilterFormState();
}

/// Applies or dismisses one set of restrictions without editing organizations.
class _FilterFormState extends State<_FilterForm> {
  /// Mutable draft containing only stable organization keys.
  late var draft = widget.initial;

  /// Labels remain readable at large scales; deleted choices can be cleared.
  Widget _picker(
    String name,
    String? value,
    Map<String, String> items,
    ValueChanged<String?> change,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(name),
      DropdownButton<String>(
        isExpanded: true,
        value: value,
        hint: Text('All ${name.toLowerCase()}'),
        items: [
          DropdownMenuItem<String>(child: Text('All ${name.toLowerCase()}')),
          if (value != null && !items.containsKey(value))
            DropdownMenuItem(
              value: value,
              child: const Text('Unavailable selection'),
            ),
          for (final e in items.entries)
            DropdownMenuItem(
              value: e.key,
              child: Text(e.value, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: (v) => setState(() => change(v)),
      ),
    ],
  );

  /// A failed options query is retryable and never shown as an empty catalog.
  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: BlocBuilder<OrganizationCubit, OrganizationState>(
        builder: (context, s) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Organization filters',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            if (s.error != null) ...[
              Text(s.error!),
              TextButton(
                onPressed: context.read<OrganizationCubit>().load,
                child: const Text('Retry'),
              ),
            ] else if (s.loading)
              const LinearProgressIndicator()
            else ...[
              _picker(
                'Projects',
                draft.project,
                {for (final e in s.projects) e.id: e.title},
                (v) => draft = (
                  project: v,
                  category: draft.category,
                  tag: draft.tag,
                ),
              ),
              _picker(
                'Categories',
                draft.category,
                {for (final e in s.categories) e.id: e.title},
                (v) => draft = (
                  project: draft.project,
                  category: v,
                  tag: draft.tag,
                ),
              ),
              _picker(
                'Tags',
                draft.tag,
                {for (final e in s.tags) e.id: e.title},
                (v) => draft = (
                  project: draft.project,
                  category: draft.category,
                  tag: v,
                ),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, draft),
                child: const Text('Apply filters'),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}
