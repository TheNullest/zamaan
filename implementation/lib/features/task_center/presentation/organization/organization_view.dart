// Reactive organization management with validated draft dialogs and confirmed restricted
// deletion.
//
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zamaan/shared/presentation/home/widgets/main_tab_app_bar.dart';

import 'organization_cubit.dart';

/// Reactive organization management with validated draft dialogs and confirmed
/// restricted deletion.
class OrganizationView extends StatelessWidget {
  /// Creates OrganizationView from its explicit dependencies and values.
  ///
  /// [key]: Optional Flutter widget identity.
  /// [createCubit]: Factory for a view-owned workflow disposed by its provider.
  /// [embedded]: Whether the view is inside the tab shell rather than a pushed route.
  const OrganizationView({
    super.key,
    required this.createCubit,
    this.embedded = false,
  });

  /// Factory for a view-owned workflow disposed by its provider.
  final OrganizationCubit Function() createCubit;

  /// Whether the view is inside the tab shell rather than a pushed route.
  final bool embedded;

  /// Renders current inputs/state; persistence commands remain delegated to workflow
  /// owners.
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => createCubit(),
    child: DefaultTabController(
      length: 3,
      child: _OrganizationContent(embedded: embedded),
    ),
  );
}

/// Internal organization content view lifecycle/draft state; resources are released on
/// disposal.
class _OrganizationContent extends StatelessWidget {
  /// Creates _OrganizationContent from its explicit dependencies and values.
  ///
  /// [embedded]: Whether the view is inside the tab shell rather than a pushed route.
  const _OrganizationContent({required this.embedded});

  /// Whether the view is inside the tab shell rather than a pushed route.
  final bool embedded;

  /// Renders current inputs/state; persistence commands remain delegated to workflow
  /// owners.
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: embedded
        ? const MainTabAppBar(title: 'Organize')
        : AppBar(title: const Text('Organize')),
    body: Column(
      children: [
        const TabBar(
          tabs: [
            Tab(text: 'Projects'),
            Tab(text: 'Categories'),
            Tab(text: 'Tags'),
          ],
        ),
        Expanded(
          child: BlocBuilder<OrganizationCubit, OrganizationState>(
            builder: (context, state) {
              final cubit = context.read<OrganizationCubit>();
              if (state.loading) {
                if (state.error == null) {
                  return const Center(child: CircularProgressIndicator());
                }
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(state.error!),
                      TextButton(
                        onPressed: cubit.load,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                );
              }
              return Column(
                children: [
                  if (state.error != null)
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        state.error!,
                        key: const ValueKey('organization-error'),
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  Expanded(
                    child: TabBarView(
                      children: [
                        _list(
                          context,
                          OrganizationKind.project,
                          [
                            for (final item in state.projects)
                              (
                                id: item.id,
                                title: item.title,
                                description: item.description,
                                save: (String title, String description) =>
                                    cubit.saveProject(item, title, description),
                              ),
                          ],
                          (title, description) =>
                              cubit.saveProject(null, title, description),
                          state.saving,
                        ),
                        _list(
                          context,
                          OrganizationKind.category,
                          [
                            for (final item in state.categories)
                              (
                                id: item.id,
                                title: item.title,
                                description: item.description,
                                save: (String title, String description) =>
                                    cubit.saveCategory(
                                      item,
                                      title,
                                      description,
                                    ),
                              ),
                          ],
                          (title, description) =>
                              cubit.saveCategory(null, title, description),
                          state.saving,
                        ),
                        _list(
                          context,
                          OrganizationKind.tag,
                          [
                            for (final item in state.tags)
                              (
                                id: item.id,
                                title: item.title,
                                description: item.description,
                                save: (String title, String description) =>
                                    cubit.saveTag(item, title, description),
                              ),
                          ],
                          (title, description) =>
                              cubit.saveTag(null, title, description),
                          state.saving,
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    ),
  );

  /// Builds one reactive organization list with create/edit/delete actions.
  Widget _list(
    BuildContext context,
    OrganizationKind kind,
    List<
      ({
        String id,
        String title,
        String? description,
        Future<bool> Function(String, String) save,
      })
    >
    items,
    Future<bool> Function(String, String) create,
    bool saving,
  ) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.all(12),
        child: FilledButton.icon(
          key: ValueKey('create-${kind.name}'),
          onPressed: saving ? null : () => _edit(context, kind, create),
          icon: const Icon(Icons.add),
          label: Text('New ${kind.name}'),
        ),
      ),
      Expanded(
        child: items.isEmpty
            ? Center(
                child: Text(
                  'No ${switch (kind) {
                    OrganizationKind.project => 'projects',
                    OrganizationKind.category => 'categories',
                    OrganizationKind.tag => 'tags',
                  }} yet.',
                ),
              )
            : ListView(
                padding: const EdgeInsets.only(bottom: 120),
                children: [
                  for (final item in items)
                    ListTile(
                      key: ValueKey('organization-${item.id}'),
                      title: Text(item.title),
                      subtitle: item.description?.isNotEmpty == true
                          ? Text(item.description!)
                          : null,
                      onTap: saving
                          ? null
                          : () => _edit(
                              context,
                              kind,
                              item.save,
                              title: item.title,
                              description: item.description,
                            ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Edit ${kind.name}',
                            onPressed: saving
                                ? null
                                : () => _edit(
                                    context,
                                    kind,
                                    item.save,
                                    title: item.title,
                                    description: item.description,
                                  ),
                            icon: const Icon(Icons.edit_outlined),
                          ),
                          IconButton(
                            tooltip: 'Delete ${kind.name}',
                            onPressed: saving
                                ? null
                                : () => _delete(
                                    context,
                                    kind,
                                    item.id,
                                    item.title,
                                  ),
                            icon: const Icon(Icons.delete_outline),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
      ),
    ],
  );

  /// Applies a draft transformation while editable, or opens the component draft dialog;
  /// persistence is deferred to save.
  Future<void> _edit(
    BuildContext context,
    OrganizationKind kind,
    Future<bool> Function(String, String) save, {
    String? title,
    String? description,
  }) => showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => BlocProvider.value(
      value: context.read<OrganizationCubit>(),
      child: _OrganizationEditor(
        kind: kind,
        title: title,
        description: description,
        save: save,
      ),
    ),
  );

  /// Requests visible confirmation before restricted deletion; assigned records remain on
  /// failure.
  Future<void> _delete(
    BuildContext context,
    OrganizationKind kind,
    String id,
    String title,
  ) async {
    final cubit = context.read<OrganizationCubit>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete ${kind.name}?'),
        content: Text(
          'Delete "$title"? Assigned records cannot be deleted. Remove task assignments first.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true && !cubit.isClosed) await cubit.delete(kind, id);
  }
}

/// Internal organization editor view lifecycle/draft state; resources are released on
/// disposal.
class _OrganizationEditor extends StatefulWidget {
  /// Creates _OrganizationEditor from its explicit dependencies and values.
  ///
  /// [title]: Human-readable name validated by the owning workflow/repository.
  /// [description]: Descriptive text; shared entity validation limits it to 500 characters.
  const _OrganizationEditor({
    required this.kind,
    required this.save,
    this.title,
    this.description,
  });

  /// Retained kind component of this organization editor value.
  final OrganizationKind kind;

  /// [title]: Human-readable name validated by the owning workflow/repository.
  /// [description]: Descriptive text; shared entity validation limits it to 500 characters.
  final String? title, description;

  /// Persists the requested draft/command before reporting success; failed writes preserve
  /// existing data.
  final Future<bool> Function(String, String) save;

  /// Creates the view-owned draft/controller lifecycle state.
  @override
  State<_OrganizationEditor> createState() => _OrganizationEditorState();
}

/// Internal organization editor state view lifecycle/draft state; resources are released
/// on disposal.
class _OrganizationEditorState extends State<_OrganizationEditor> {
  /// Controller retaining the title text draft on failure; disposed with the editor.
  late final _title = TextEditingController(text: widget.title);

  /// Controller retaining the description text draft on failure; disposed with the editor.
  late final _description = TextEditingController(text: widget.description);

  /// Validation identity for the current editor form.
  final _form = GlobalKey<FormState>();

  /// Whether a save was attempted; gates display of asynchronous command errors.
  bool _submitted = false;

  /// Releases owned controllers/subscriptions before discarding this presentation owner.
  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  /// Renders current inputs/state; persistence commands remain delegated to workflow
  /// owners.
  @override
  Widget build(BuildContext context) =>
      BlocBuilder<OrganizationCubit, OrganizationState>(
        builder: (context, state) => PopScope(
          canPop: !state.saving,
          child: AlertDialog(
            title: Text(
              '${widget.title == null ? 'New' : 'Edit'} ${widget.kind.name}',
            ),
            content: SingleChildScrollView(
              child: Form(
                key: _form,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      key: const ValueKey('organization-title'),
                      controller: _title,
                      enabled: !state.saving,
                      autofocus: true,
                      decoration: const InputDecoration(labelText: 'Name'),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Name is required.'
                          : null,
                    ),
                    TextFormField(
                      key: const ValueKey('organization-description'),
                      controller: _description,
                      enabled: !state.saving,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Description',
                      ),
                      validator: (value) => (value?.length ?? 0) > 500
                          ? 'Description cannot exceed 500 characters.'
                          : null,
                    ),
                    if (_submitted && state.error != null)
                      Text(
                        state.error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: state.saving ? null : () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: state.saving
                    ? null
                    : () async {
                        if (!_form.currentState!.validate()) return;
                        setState(() => _submitted = true);
                        final saved = await widget.save(
                          _title.text.trim(),
                          _description.text.trim(),
                        );
                        if (saved && context.mounted) Navigator.pop(context);
                      },
                child: Text(state.saving ? 'Saving...' : 'Save'),
              ),
            ],
          ),
        ),
      );
}
