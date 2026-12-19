// Profile settings remain local; recovery entry continues to belong to startup.
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:zamaan/features/auth/domain/repositories/user_repository.dart';
import 'package:zamaan/features/recovery/recovery_entry.dart';
import 'package:zamaan/shared/domain/repositories/current_user_provider.dart';
import 'package:zamaan/shared/presentation/design/zamaan_design.dart';
import 'package:zamaan/shared/presentation/preferences/display_preferences.dart';
import 'package:zamaan/shared/presentation/preferences/regional_preferences.dart';
import 'package:zamaan/features/task_center/domain/entities/schedule/recurrence_rule.dart';

/// Renders settings copy in the current supported presentation locale.
String _settingsText(BuildContext context, String english, String persian) =>
    Localizations.localeOf(context).languageCode == 'fa' ? persian : english;

/// Edits local profile fields and exposes committed display preferences without
/// granting authority over remote accounts, backups or business records.
class LocalProfileScreen extends StatefulWidget {
  /// [repository] persists profile edits; [identity] identifies their owner.
  const LocalProfileScreen({
    super.key,
    required this.repository,
    required this.identity,
  });

  /// Persistence contract for the currently selected local profile.
  final UserRepository repository;

  /// Local owner selection, independent of remote authentication.
  final CurrentUserProvider identity;

  /// Retains profile drafts across layout and preference changes.
  @override
  State<LocalProfileScreen> createState() => _LocalProfileScreenState();
}

/// Owns the editable draft and profile-save lifecycle; the mode preference is
/// observed separately from the composition-owned notifier.
class _LocalProfileScreenState extends State<LocalProfileScreen> {
  /// Unsaved name, retained even if validation or persistence fails.
  late final _name = TextEditingController(
    text: widget.identity.currentUser?.displayName,
  );

  /// Unsaved optional email, retained independently of the name.
  late final _email = TextEditingController(
    text: widget.identity.currentUser?.email,
  );

  /// Prevents another save while the current write is pending.
  bool _saving = false;

  /// True when the local draft requires a nonempty display name.
  bool _nameRequired = false;

  /// Repository failure, retained until the next attempted profile save.
  String? _error;

  /// Persists trimmed values through the existing repository. The form never
  /// writes a profile or preference directly to the database.
  Future<void> _save() async {
    final user = widget.identity.currentUser;
    if (_saving || user == null) return;
    if (_name.text.trim().isEmpty) {
      setState(() {
        _nameRequired = true;
        _error = null;
      });
      return;
    }
    setState(() {
      _saving = true;
      _nameRequired = false;
      _error = null;
    });
    final result = await widget.repository.updateUserProfile(
      user.copyWith(
        displayName: _name.text.trim(),
        email: _email.text.trim(),
        clearEmail: _email.text.trim().isEmpty,
      ),
    );
    if (!mounted) return;
    setState(() {
      _saving = false;
    });
    result.fold(
      (failure) => setState(() {
        _error = failure.message;
      }),
      (_) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _settingsText(context, 'Profile saved', 'نمایه ذخیره شد'),
          ),
        ),
      ),
    );
  }

  /// Releases the draft controllers when the settings route is removed.
  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  /// Builds the existing profile form inside its own bounded surface.
  Widget _profile(BuildContext context) => EditorSection(
    title: _settingsText(context, 'Local profile', 'نمایهٔ محلی'),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          _settingsText(
            context,
            'Your profile is stored on this device. No account is required.',
            'نمایهٔ شما روی همین دستگاه ذخیره می‌شود و به حساب آنلاین نیاز ندارد.',
          ),
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 16),
        TextField(
          key: const ValueKey('profile-name'),
          controller: _name,
          enabled: !_saving,
          decoration: InputDecoration(
            labelText: _settingsText(context, 'Display name', 'نام نمایشی'),
            errorText: _nameRequired
                ? _settingsText(
                    context,
                    'Display name is required.',
                    'نام نمایشی الزامی است.',
                  )
                : null,
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const ValueKey('profile-email'),
          controller: _email,
          enabled: !_saving,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(
            labelText: _settingsText(
              context,
              'Email (optional)',
              'ایمیل (اختیاری)',
            ),
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(
            _error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ],
        const SizedBox(height: 16),
        FilledButton.icon(
          key: const ValueKey('settings-save-profile'),
          onPressed: _saving ? null : _save,
          icon: const Icon(Icons.save_outlined),
          label: Text(
            _saving
                ? _settingsText(context, 'Saving…', 'در حال ذخیره…')
                : _settingsText(context, 'Save profile', 'ذخیرهٔ نمایه'),
          ),
        ),
      ],
    ),
  );

  /// Shows the actual theme and locale and the independent profile-local
  /// regional controls. Theme continues to follow the system.
  Widget _appearance(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final persian = Localizations.localeOf(context).languageCode == 'fa';
    return EditorSection(
      title: _settingsText(context, 'Appearance & language', 'ظاهر و زبان'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _SettingsModeControl(),
          const Divider(height: 32),
          _SettingsDetail(
            icon: dark ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
            title: _settingsText(context, 'Theme', 'پوسته'),
            detail: dark
                ? _settingsText(
                    context,
                    'Dark · follows system',
                    'تیره · مطابق دستگاه',
                  )
                : _settingsText(
                    context,
                    'Light · follows system',
                    'روشن · مطابق دستگاه',
                  ),
          ),
          const SizedBox(height: 16),
          _SettingsDetail(
            icon: Icons.language,
            title: _settingsText(context, 'Language', 'زبان'),
            detail: persian ? 'فارسی' : 'English',
          ),
          const _RegionalSettingsControl(),
          const SizedBox(height: 8),
          Text(
            _settingsText(
              context,
              'Theme follows the device. Language can follow the device or a saved local preference.',
              'پوسته از دستگاه پیروی می‌کند. زبان می‌تواند مطابق دستگاه یا تنظیم ذخیره‌شدهٔ محلی باشد.',
            ),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  /// Explains local data and backup scope before opening startup-owned recovery.
  /// The entry delegates availability and file selection to the recovery scene.
  Widget _data(BuildContext context) => EditorSection(
    title: _settingsText(context, 'Data & privacy', 'داده‌ها و حریم خصوصی'),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SettingsDetail(
          icon: Icons.storage_outlined,
          title: _settingsText(context, 'Local storage', 'ذخیره‌سازی محلی'),
          detail: _settingsText(
            context,
            'Works without an online account.',
            'بدون حساب آنلاین کار می‌کند.',
          ),
        ),
        if (RecoveryEntry.maybeOf(context) != null) ...[
          const SizedBox(height: 16),
          Text(
            _settingsText(
              context,
              'When available, a backup includes task history, effort estimates and recorded organization.',
              'در صورت دسترسی، نسخهٔ پشتیبان شامل تاریخچهٔ کارها، برآورد تلاش و سازمان‌دهی ثبت‌شده است.',
            ),
          ),
          const SizedBox(height: 12),
          RecoveryEntryButton(fresh: false, enabled: !_saving),
        ],
      ],
    ),
  );

  /// Keeps compact layouts scrollable and wide layouts in two bounded columns.
  /// The controllers remain owned by this state, regardless of column placement.
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(_settingsText(context, 'Settings', 'تنظیمات'))),
    body: SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final wide =
                    constraints.maxWidth >=
                    840 *
                        MediaQuery.textScalerOf(context)
                            .scale(1)
                            .clamp(1.0, 1.3);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      _settingsText(context, 'Your workspace', 'فضای کاری شما'),
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 12),
                    if (wide)
                      Row(
                        key: const ValueKey('settings-wide-layout'),
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: _profile(context)),
                          const SizedBox(width: 24),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _appearance(context),
                                const SizedBox(height: 16),
                                _data(context),
                              ],
                            ),
                          ),
                        ],
                      )
                    else ...[
                      _profile(context),
                      const SizedBox(height: 16),
                      _appearance(context),
                      const SizedBox(height: 16),
                      _data(context),
                    ],
                  ],
                );
              },
            ),
          ),
        ),
      ),
    ),
  );
}

/// Settings-specific visible mode choices. The existing profile preference
/// notifier still commits the selected mode and reports storage failures.
final class _SettingsModeControl extends StatelessWidget {
  /// Builds the selector from the nearest composition-owned preference scope.
  const _SettingsModeControl();

  /// Uses wrap rather than a fixed horizontal control for narrow and RTL hosts.
  @override
  Widget build(BuildContext context) {
    final preferences = DisplayModeScope.watch(context);
    if (preferences == null || !preferences.available) {
      return Text(
        _settingsText(
          context,
          'Display mode is unavailable.',
          'حالت نمایش در دسترس نیست.',
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _settingsText(context, 'Display mode', 'حالت نمایش'),
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 8),
        Text(
          _settingsText(
            context,
            'Simple shows essential controls. Advanced exposes more configuration without changing your records.',
            'حالت ساده کنترل‌های ضروری و حالت پیشرفته تنظیمات بیشتری را بدون تغییر سوابق نشان می‌دهد.',
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final mode in DisplayMode.values)
              ChoiceChip(
                key: ValueKey('settings-mode-${mode.name}'),
                label: Text(
                  mode == DisplayMode.simple
                      ? _settingsText(context, 'Simple Mode', 'حالت ساده')
                      : _settingsText(context, 'Advanced Mode', 'حالت پیشرفته'),
                ),
                selected: preferences.mode == mode,
                onSelected: preferences.busy
                    ? null
                    : (selected) {
                        if (selected) {
                          unawaited(preferences.setMode(mode));
                        }
                      },
              ),
          ],
        ),
        if (preferences.busy) ...[
          const SizedBox(height: 8),
          const LinearProgressIndicator(),
        ],
        if (preferences.error != null) ...[
          const SizedBox(height: 8),
          Text(
            _settingsText(
              context,
              'Could not load or save the display mode.',
              'بارگذاری یا ذخیرهٔ حالت نمایش ممکن نبود.',
            ),
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
          TextButton(
            onPressed: preferences.busy
                ? null
                : () => unawaited(preferences.retry()),
            child: Text(
              _settingsText(
                context,
                'Reload saved mode',
                'بارگذاری حالت ذخیره‌شده',
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Selects independent language and calendar preferences without saving the
/// profile form. The workspace notifier owns storage and profile lifetimes.
final class _RegionalSettingsControl extends StatelessWidget {
  /// Creates the compact wrapping selector.
  const _RegionalSettingsControl();

  /// Presents committed values, explicit pending state and recoverable errors.
  @override
  Widget build(BuildContext context) {
    final preferences = RegionalPreferenceScope.watch(context);
    if (preferences == null || !preferences.available) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final language in WorkspaceLanguage.values)
              ChoiceChip(
                key: ValueKey('settings-language-${language.name}'),
                label: Text(switch (language) {
                  WorkspaceLanguage.system => _settingsText(
                    context,
                    'System language',
                    'زبان دستگاه',
                  ),
                  WorkspaceLanguage.english => 'English',
                  WorkspaceLanguage.persian => 'فارسی',
                }),
                selected: preferences.language == language,
                onSelected: preferences.busy
                    ? null
                    : (selected) {
                        if (selected) {
                          unawaited(preferences.setLanguage(language));
                        }
                      },
              ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          _settingsText(context, 'Display calendar', 'تقویم نمایشی'),
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final calendar in ScheduleCalendar.values)
              ChoiceChip(
                key: ValueKey('settings-calendar-${calendar.name}'),
                label: Text(
                  calendar == ScheduleCalendar.gregorian
                      ? _settingsText(context, 'Gregorian', 'میلادی')
                      : _settingsText(context, 'Jalali', 'جلالی'),
                ),
                selected: preferences.calendar == calendar,
                onSelected: preferences.busy
                    ? null
                    : (selected) {
                        if (selected) {
                          unawaited(preferences.setCalendar(calendar));
                        }
                      },
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          _settingsText(
            context,
            'Changes display dates, not saved recurrence rules or recorded activity. History and Reports can override the display for the current view.',
            'تاریخ‌های نمایشی تغییر می‌کنند، نه قواعد تکرار یا فعالیت‌های ثبت‌شده. در تاریخچه و گزارش‌ها می‌توانید نمایش همین صفحه را تغییر دهید.',
          ),
        ),
        if (preferences.busy) ...[
          const SizedBox(height: 8),
          const LinearProgressIndicator(),
        ],
        if (preferences.failed) ...[
          const SizedBox(height: 8),
          Text(
            _settingsText(
              context,
              'Could not load or save regional preferences.',
              'بارگذاری یا ذخیرهٔ تنظیمات زبان و تقویم ممکن نبود.',
            ),
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
          TextButton(
            onPressed: preferences.busy
                ? null
                : () => unawaited(preferences.retry()),
            child: Text(
              _settingsText(
                context,
                'Reload regional preferences',
                'بارگذاری دوبارهٔ تنظیمات زبان و تقویم',
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// An informational setting with a leading icon and wrapping value text.
final class _SettingsDetail extends StatelessWidget {
  /// [title] identifies the setting and [detail] reports its current state.
  const _SettingsDetail({
    required this.icon,
    required this.title,
    required this.detail,
  });

  /// Visual category identifier; the adjacent title carries its meaning.
  final IconData icon;

  /// Localized setting name.
  final String title;

  /// Localized value or concise description.
  final String detail;

  /// Uses directional layout and allows all text to wrap at large text scales.
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Icon(icon, color: Theme.of(context).colorScheme.primary),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 4),
            Text(detail),
          ],
        ),
      ),
    ],
  );
}
