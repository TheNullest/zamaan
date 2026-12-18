// Reactive organization management with validated draft dialogs and confirmed restricted
// deletion.
//
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:zamaan/shared/presentation/home/widgets/main_tab_app_bar.dart';
import 'package:zamaan/shared/presentation/design/zamaan_design.dart';

import '../work_search.dart';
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

/// Organization tabs retain their independent search text while mounted.
class _OrganizationContent extends StatefulWidget {
  /// Creates _OrganizationContent from its explicit dependencies and values.
  ///
  /// [embedded]: Whether the view is inside the tab shell rather than a pushed route.
  const _OrganizationContent({required this.embedded});

  /// Whether the view is inside the tab shell rather than a pushed route.
  final bool embedded;

  /// Retains search terms for each tab independently.
  @override
  State<_OrganizationContent> createState() => _OrganizationContentState();
}

/// Owns presentation-only search text for each organization kind.
class _OrganizationContentState extends State<_OrganizationContent> {
  /// Raw text is retained across tab switches and reactive catalog updates.
  final _queries = <OrganizationKind, String>{};

  /// Builds the organization workspace from its profile-scoped catalog.
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: widget.embedded
        ? const MainTabAppBar(title: 'Organize')
        : AppBar(title: Text(_text(context, 'Organize', 'سازمان‌دهی'))),
    body: Column(
      children: [
        TabBar(
          isScrollable: true,
          tabAlignment: TabAlignment.center,
          tabs: [
            for (final kind in OrganizationKind.values)
              Tab(text: _plural(context, kind)),
          ],
        ),
        Expanded(
          child: BlocBuilder<OrganizationCubit, OrganizationState>(
            builder: (context, state) {
              final cubit = context.read<OrganizationCubit>();
              if (state.revoked) {
                return Center(child: Text(_revokedOrganizationText(context)));
              }
              if (state.loading) {
                if (state.error == null) {
                  return const Center(child: CircularProgressIndicator());
                }
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_organizationError(context, state.error!)),
                      TextButton(
                        onPressed: cubit.load,
                        child: Text(_text(context, 'Retry', 'تلاش دوباره')),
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
                        _organizationError(context, state.error!),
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
                                remove: () => cubit.deleteProject(item),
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
                                remove: () => cubit.deleteCategory(item),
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
                                remove: () => cubit.deleteTag(item),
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

  /// Displays committed records in a bounded, scrollable workspace. The active kind
  /// supplies the only contextual creation action; no new persistence is owned here.
  Widget _list(
    BuildContext context,
    OrganizationKind kind,
    List<
      ({
        String id,
        String title,
        String? description,
        Future<bool> Function(String, String) save,
        Future<bool> Function() remove,
      })
    >
    items,
    Future<bool> Function(String, String) create,
    bool saving,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final terms = workSearchTerms(_queries[kind] ?? '');
    final visible = items.where(
      (item) => matchesWorkSearch(terms, [item.title, item.description]),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final inset = constraints.maxWidth < 600 ? 12.0 : 24.0;
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1040),
            child: ListView(
              key: PageStorageKey('organization-list-${kind.name}'),
              padding: EdgeInsets.fromLTRB(inset, 16, inset, 104),
              children: [
                EditorSection(
                  child: Wrap(
                    spacing: 16,
                    runSpacing: 12,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    alignment: WrapAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(_icon(kind), color: colors.secondary, size: 28),
                          const SizedBox(height: 8),
                          Text(
                            _description(context, kind),
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _text(
                              context,
                              '${items.length} saved',
                              '${items.length} مورد ذخیره‌شده',
                            ),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      FilledButton.icon(
                        key: ValueKey('create-${kind.name}'),
                        onPressed: saving
                            ? null
                            : () => _edit(context, kind, create),
                        icon: const Icon(Icons.add),
                        label: Text(_action(context, kind, 'New', 'جدید')),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (items.isNotEmpty) ...[
                  TextFormField(
                    key: ValueKey(('organization-search', kind)),
                    initialValue: _queries[kind],
                    onChanged: (value) =>
                        setState(() => _queries[kind] = value),
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search),
                      labelText: _text(
                        context,
                        'Search ${_plural(context, kind).toLowerCase()}',
                        'جست‌وجوی ${_plural(context, kind)}',
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                if (items.isNotEmpty && visible.isEmpty)
                  EditorSection(
                    child: Text(
                      _text(
                        context,
                        'No matching records.',
                        'مورد مطابقی یافت نشد.',
                      ),
                    ),
                  ),
                if (items.isEmpty)
                  EditorSection(
                    child: Column(
                      children: [
                        Icon(
                          _icon(kind),
                          size: 40,
                          color: colors.onSurfaceVariant,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          _empty(context, kind),
                          style: theme.textTheme.titleMedium,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _text(
                            context,
                            'Use the button above to get started.',
                            'برای شروع از دکمهٔ بالا استفاده کنید.',
                          ),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                for (final item in visible)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _recordCard(
                      context,
                      kind,
                      item.id,
                      item.title,
                      item.description,
                      saving
                          ? null
                          : () => _edit(
                              context,
                              kind,
                              item.save,
                              title: item.title,
                              description: item.description,
                            ),
                      saving
                          ? null
                          : () =>
                                _delete(context, kind, item.title, item.remove),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Shows the complete stored title and description, with separate accessible
  /// edit and delete controls. Narrow cards stack controls below the label.
  Widget _recordCard(
    BuildContext context,
    OrganizationKind kind,
    String id,
    String title,
    String? description,
    VoidCallback? edit,
    VoidCallback? delete,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Material(
      key: ValueKey('organization-$id'),
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(ZamaanDesign.radius),
        side: BorderSide(color: colors.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final label = InkWell(
              onTap: edit,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(_icon(kind), color: colors.secondary),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: theme.textTheme.titleMedium),
                          if (description?.isNotEmpty == true) ...[
                            const SizedBox(height: 4),
                            Text(
                              description!,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
            final actions = Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: _action(context, kind, 'Edit', 'ویرایش'),
                  onPressed: edit,
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: _action(context, kind, 'Delete', 'حذف'),
                  onPressed: delete,
                  icon: Icon(
                    Icons.delete_outline,
                    color: delete == null ? null : colors.error,
                  ),
                ),
              ],
            );
            final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
            if (constraints.maxWidth < 320 * scale) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  label,
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: actions,
                  ),
                ],
              );
            }
            return Row(
              children: [
                Expanded(child: label),
                actions,
              ],
            );
          },
        ),
      ),
    );
  }

  /// Applies a draft transformation while editable, or opens the component draft dialog;
  /// persistence is deferred to save.
  Future<void> _edit(
    BuildContext context,
    OrganizationKind kind,
    Future<bool> Function(String, String) save, {
    String? title,
    String? description,
  }) => openOrganizationEditor(
    context,
    kind,
    save,
    title: title,
    description: description,
  );

  /// Confirms the captured row, not whatever currently shares its identity.
  /// Profile loss hides the old owner's title and revokes the command.
  Future<void> _delete(
    BuildContext context,
    OrganizationKind kind,
    String title,
    Future<bool> Function() remove,
  ) async {
    final cubit = context.read<OrganizationCubit>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: BlocBuilder<OrganizationCubit, OrganizationState>(
          builder: (context, state) => state.revoked
              ? _revokedOrganizationDialog(context)
              : AlertDialog(
                  title: Text(
                    _action(context, kind, 'Delete', 'حذف') +
                        _text(context, '?', '؟'),
                  ),
                  content: Text(
                    _text(
                      context,
                      'Delete "$title"? Assigned records cannot be deleted. Remove task assignments first.',
                      '«$title» حذف شود؟ موارد تخصیص‌یافته قابل حذف نیستند. ابتدا تخصیص کارها را بردارید.',
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: Text(_text(context, 'Cancel', 'انصراف')),
                    ),
                    FilledButton(
                      onPressed: state.saving
                          ? null
                          : () => Navigator.pop(context, true),
                      child: Text(_text(context, 'Delete', 'حذف')),
                    ),
                  ],
                ),
        ),
      ),
    );
    if (confirmed == true && !cubit.isClosed && !cubit.state.revoked) {
      await remove();
    }
  }
}

/// Opens the checked organization form from management or task assignment.
/// [save] decides whether the committed write closes the dialog. The form
/// reuses the caller's catalog and retains input on a failed write.
Future<void> openOrganizationEditor(
  BuildContext context,
  OrganizationKind kind,
  Future<bool> Function(String, String) save, {
  String? title,
  String? description,
}) {
  final cubit = context.read<OrganizationCubit>();
  return showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => BlocProvider.value(
      value: cubit,
      child: _OrganizationEditor(
        kind: kind,
        title: title,
        description: description,
        save: save,
      ),
    ),
  );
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
  Widget build(
    BuildContext context,
  ) => BlocBuilder<OrganizationCubit, OrganizationState>(
    builder: (context, state) => state.revoked
        ? _revokedOrganizationDialog(context)
        : PopScope(
            canPop: !state.saving,
            child: AlertDialog(
              title: Text(
                widget.title == null
                    ? _action(context, widget.kind, 'New', 'جدید')
                    : _action(context, widget.kind, 'Edit', 'ویرایش'),
              ),
              content: SizedBox(
                width: 440,
                child: SingleChildScrollView(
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
                          decoration: InputDecoration(
                            labelText: _text(context, 'Name', 'نام'),
                          ),
                          validator: (value) =>
                              value == null || value.trim().isEmpty
                              ? _text(
                                  context,
                                  'Name is required.',
                                  'نام الزامی است.',
                                )
                              : null,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          key: const ValueKey('organization-description'),
                          controller: _description,
                          enabled: !state.saving,
                          maxLines: 3,
                          decoration: InputDecoration(
                            labelText: _text(context, 'Description', 'توضیحات'),
                          ),
                          validator: (value) => (value?.length ?? 0) > 500
                              ? _text(
                                  context,
                                  'Description cannot exceed 500 characters.',
                                  'توضیحات نباید بیش از ۵۰۰ نویسه باشد.',
                                )
                              : null,
                        ),
                        if (_submitted && state.error != null)
                          Text(
                            _organizationError(context, state.error!),
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: state.saving ? null : () => Navigator.pop(context),
                  child: Text(_text(context, 'Cancel', 'انصراف')),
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
                  child: Text(
                    state.saving
                        ? _text(context, 'Saving...', 'در حال ذخیره…')
                        : _text(context, 'Save', 'ذخیره'),
                  ),
                ),
              ],
            ),
          ),
  );
}

/// Displays the available English failure or Persian recovery guidance.
String _organizationError(BuildContext context, String error) => _text(
  context,
  error,
  'عملیات انجام نشد. نام، تخصیص‌ها و تغییرات اخیر را بررسی کنید و دوباره تلاش کنید.',
);

/// Localized message shown without any retained record or draft information.
String _revokedOrganizationText(BuildContext context) => _text(
  context,
  'Profile changed. Close and reopen organization.',
  'نمایه تغییر کرده است. بخش سازمان‌دهی را ببندید و دوباره باز کنید.',
);

/// Replaces a revoked dialog with a neutral, closable message.
Widget _revokedOrganizationDialog(BuildContext context) => AlertDialog(
  content: Text(_revokedOrganizationText(context)),
  actions: [
    TextButton(
      onPressed: () => Navigator.pop(context),
      child: Text(_text(context, 'Close', 'بستن')),
    ),
  ],
);

/// Selects presentation copy using the existing application locale.
String _text(BuildContext context, String en, String fa) =>
    Localizations.maybeLocaleOf(context)?.languageCode == 'fa' ? fa : en;

/// Returns the tab label for the committed organization kind.
String _plural(BuildContext context, OrganizationKind kind) => switch (kind) {
  OrganizationKind.project => _text(context, 'Projects', 'پروژه‌ها'),
  OrganizationKind.category => _text(context, 'Categories', 'دسته‌ها'),
  OrganizationKind.tag => _text(context, 'Tags', 'برچسب‌ها'),
};

/// Short descriptive heading that does not repeat the tab label.
String _description(BuildContext context, OrganizationKind kind) =>
    switch (kind) {
      OrganizationKind.project => _text(
        context,
        'Group related work',
        'کارهای مرتبط را گروه‌بندی کنید',
      ),
      OrganizationKind.category => _text(
        context,
        'Classify your tasks',
        'کارهای خود را دسته‌بندی کنید',
      ),
      OrganizationKind.tag => _text(
        context,
        'Label work across groups',
        'به کارها برچسب بدهید',
      ),
    };

/// Localizes singular action labels while retaining existing English semantics.
String _action(
  BuildContext context,
  OrganizationKind kind,
  String en,
  String fa,
) {
  final noun = switch (kind) {
    OrganizationKind.project => 'پروژه',
    OrganizationKind.category => 'دسته',
    OrganizationKind.tag => 'برچسب',
  };
  return _text(
    context,
    '$en ${kind.name}',
    fa == 'جدید' ? '$noun $fa' : '$fa $noun',
  );
}

/// Explicit empty-state copy for each kind.
String _empty(BuildContext context, OrganizationKind kind) => switch (kind) {
  OrganizationKind.project => _text(
    context,
    'No projects yet.',
    'هنوز پروژه‌ای ندارید.',
  ),
  OrganizationKind.category => _text(
    context,
    'No categories yet.',
    'هنوز دسته‌ای ندارید.',
  ),
  OrganizationKind.tag => _text(context, 'No tags yet.', 'هنوز برچسبی ندارید.'),
};

/// Non-authoritative iconography for organization types.
IconData _icon(OrganizationKind kind) => switch (kind) {
  OrganizationKind.project => Icons.folder_outlined,
  OrganizationKind.category => Icons.category_outlined,
  OrganizationKind.tag => Icons.sell_outlined,
};
