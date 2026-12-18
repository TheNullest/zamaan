import 'package:material_ui/material_ui.dart';

import '../../domain/entities/schedule/recurrence_rule.dart';
import '../../domain/entities/schedule/schedule_definition.dart';
import 'schedule_draft.dart';

/// Bilingual copy shared by the scheduling editors and calendar entry points.
enum ScheduleText {
  /// Date and timing.
  dateTiming('Date and timing', 'تاریخ و زمان'),

  /// Choose Gregorian date.
  pickGregorian('Choose Gregorian date', 'انتخاب تاریخ میلادی'),

  /// Schedule type.
  shape('Schedule type', 'نوع برنامه'),

  /// Date only.
  dateOnly('Date only', 'فقط تاریخ'),

  /// Specific time.
  point('Specific time', 'زمان مشخص'),

  /// Time range.
  range('Time range', 'بازهٔ زمانی'),

  /// Range ends.
  rangeEnds('Range ends', 'پایان بازه'),

  /// Same day.
  sameDay('Same day', 'همان روز'),

  /// Next day.
  nextDay('Next day', 'روز بعد'),

  /// Repeat.
  repeat('Repeat', 'تکرار'),

  /// Advanced configuration.
  advanced('Advanced configuration', 'تنظیمات پیشرفته'),

  /// Calendar.
  calendar('Calendar', 'تقویم'),

  /// Changing calendars keeps the entered numbers. Enter dates in the selected calendar.
  calendarHelp(
    'Changing calendars keeps the entered numbers. Enter dates in the selected calendar.',
    'با تغییر تقویم، اعداد واردشده حفظ می‌شوند. تاریخ را بر اساس تقویم انتخاب‌شده وارد کنید.',
  ),

  /// Changing calendars keeps the entered numbers. Enter a date in the selected calendar.
  destinationCalendarHelp(
    'Changing calendars keeps the entered numbers. Enter a date in the selected calendar.',
    'با تغییر تقویم، اعداد واردشده حفظ می‌شوند. تاریخ را بر اساس تقویم انتخاب‌شده وارد کنید.',
  ),

  /// Number of selected units.
  units('Number of selected units', 'تعداد واحدهای انتخاب‌شده'),

  /// Interval unit.
  unit('Interval unit', 'واحد فاصلهٔ تکرار'),

  /// Repeat ends.
  repeatEnds('Repeat ends', 'پایان تکرار'),

  /// No end.
  noEnd('No end', 'بدون پایان'),

  /// After a count.
  endAfterCount('After a count', 'پس از تعداد مشخص'),

  /// On a date.
  endOnDate('On a date', 'در تاریخ مشخص'),

  /// Counts valid slots, including manual skips.
  countHelp(
    'Counts valid slots, including manual skips.',
    'رخدادهای معتبر، از جمله رخدادهای ردشده به‌صورت دستی، شمرده می‌شوند.',
  ),

  /// Inclusive in the selected calendar.
  inclusive(
    'Inclusive in the selected calendar',
    'شامل این تاریخ در تقویم انتخاب‌شده',
  ),

  /// Time zone.
  zone('Time zone', 'منطقهٔ زمانی'),

  /// Follow device.
  device('Follow device', 'پیروی از دستگاه'),

  /// Fixed named zone.
  fixed('Fixed named zone', 'منطقهٔ زمانی ثابت'),

  /// The name is stored; zone resolution comes later.
  zoneHelp(
    'The name is stored; zone resolution comes later.',
    'نام منطقه ذخیره می‌شود و هنگام زمان‌بندی به کار می‌رود.',
  ),

  /// Weekdays.
  weekdays('Weekdays', 'روزهای هفته'),

  /// Missing dates.
  missingDates('Missing dates', 'تاریخ‌های ناموجود'),

  /// Choose a policy.
  choosePolicy('Choose a policy', 'انتخاب روش'),

  /// Skip invalid dates.
  skipInvalid('Skip invalid dates', 'رد کردن تاریخ‌های نامعتبر'),

  /// Use last valid date.
  clampInvalid('Use last valid date', 'استفاده از آخرین تاریخ معتبر'),

  /// New schedule.
  newSchedule('New schedule', 'برنامهٔ جدید'),

  /// Edit schedule.
  editSchedule('Edit schedule', 'ویرایش برنامه'),

  /// Task schedule.
  taskSchedule('Task schedule', 'برنامهٔ کار'),

  /// Subtask schedule.
  subtaskSchedule('Subtask schedule', 'برنامهٔ زیرکار'),

  /// Hide advanced options.
  hideAdvanced('Hide advanced options', 'پنهان کردن گزینه‌های پیشرفته'),

  /// Advanced options.
  advancedOptions('Advanced options', 'گزینه‌های پیشرفته'),

  /// Show advanced options.
  showAdvanced('Show advanced options', 'نمایش گزینه‌های پیشرفته'),

  /// Additional configuration is included in this schedule.
  additional(
    'Additional configuration is included in this schedule.',
    'این برنامه تنظیمات دیگری هم دارد.',
  ),

  /// Schedule summary.
  summary('Schedule summary', 'خلاصهٔ برنامه'),

  /// Complete the required options to summarize this rule.
  summaryIncomplete(
    'Complete the required options to summarize this rule.',
    'برای دیدن خلاصه، گزینه‌های الزامی را تکمیل کنید.',
  ),

  /// Check the highlighted schedule fields.
  checkFields(
    'Check the highlighted schedule fields.',
    'فیلدهای مشخص‌شده را بررسی کنید.',
  ),

  /// Cancel.
  cancel('Cancel', 'انصراف'),

  /// Saving.
  saving('Saving…', 'در حال ذخیره…'),

  /// Save schedule.
  saveSchedule('Save schedule', 'ذخیرهٔ برنامه'),

  /// Edit series.
  editSeries('Edit series', 'ویرایش سری'),

  /// Preparing preview.
  preparing('Preparing preview…', 'در حال آماده‌سازی پیش‌نمایش…'),

  /// Confirm changes.
  confirmChanges('Confirm changes', 'تأیید تغییرات'),

  /// Cancel preview.
  cancelPreview('Cancel preview', 'لغو پیش‌نمایش'),

  /// Saving changes. Closing the editor will not cancel this write.
  savingSeries(
    'Saving changes. Closing the editor will not cancel this write.',
    'در حال ذخیرهٔ تغییرات. بستن ویرایشگر، ذخیره را لغو نمی‌کند.',
  ),

  /// This editor is unavailable for the selected profile.
  unavailableProfile(
    'This editor is unavailable for the selected profile.',
    'ویرایشگر برای نمایهٔ انتخاب‌شده در دسترس نیست.',
  ),

  /// Series changes saved.
  seriesSaved('Series changes saved.', 'تغییرات سری ذخیره شد.'),

  /// Done.
  done('Done', 'تمام'),

  /// Editing scope.
  scope('Editing scope', 'دامنهٔ ویرایش'),

  /// This and future occurrences.
  suffix('This and future occurrences', 'این رخداد و رخدادهای بعدی'),

  /// Entire series.
  whole('Entire series', 'کل سری'),

  /// Historical and protected records remain subject to preservation rules.
  preserve(
    'Historical and protected records remain subject to preservation rules.',
    'رخدادهای انجام‌شده و فعالیت‌های ثبت‌شده حفظ می‌شوند.',
  ),

  /// Reload.
  reload('Reload', 'بارگیری دوباره'),

  /// Schedule changes.
  changes('Schedule changes', 'تغییرات برنامه'),

  /// Inherit remaining ending.
  inherit('Inherit remaining ending', 'حفظ پایان فعلی تکرار'),

  /// Replacement ending fields are ignored.
  inheritYes(
    'Replacement ending fields are ignored.',
    'پایان سری طبق برنامهٔ فعلی محاسبه می‌شود.',
  ),

  /// Use the replacement ending.
  inheritNo('Use the replacement ending.', 'پایان جدید را اعمال کنید.'),

  /// Historical timezone (optional).
  historicalZone(
    'Historical timezone (optional)',
    'منطقهٔ زمانی سوابق (اختیاری)',
  ),

  /// Named zone for historical records, not the replacement zone.
  historicalHelp(
    'Named zone for historical records, not the replacement zone.',
    'منطقهٔ زمانی نام‌گذاری‌شده برای بررسی سوابق گذشته.',
  ),

  /// Hide details.
  hideDetails('Hide details', 'پنهان کردن جزئیات'),

  /// Show details.
  showDetails('Show details', 'نمایش جزئیات'),

  /// Preview changes.
  preview('Preview changes', 'پیش‌نمایش تغییرات'),

  /// Review and confirm.
  review('Review and confirm', 'بازبینی و تأیید'),

  /// Preview changes to review the exact proposal before saving.
  reviewHelp(
    'Preview changes to review the exact proposal before saving.',
    'پیش‌نمایش را باز کنید و تغییرات را پیش از ذخیره بررسی کنید.',
  ),

  /// Loading scheduling context.
  loadingContext(
    'Loading scheduling context…',
    'در حال بارگیری اطلاعات زمان‌بندی…',
  ),

  /// The series changed. Reload and preview again.
  staleSeries(
    'The series changed. Reload and preview again.',
    'سری تغییر کرده است. دوباره بارگیری کنید و پیش‌نمایش را ببینید.',
  ),

  /// This scheduling context is unavailable.
  missingSeries(
    'This scheduling context is unavailable.',
    'اطلاعات این زمان‌بندی در دسترس نیست.',
  ),

  /// The replacement intent is not valid.
  invalidSeries(
    'The replacement intent is not valid.',
    'زمان‌بندی جایگزین معتبر نیست.',
  ),

  /// Protected history prevents this change.
  protectedSeries(
    'Protected history prevents this change.',
    'سوابق محافظت‌شده مانع این تغییر می‌شوند.',
  ),

  /// The change cannot be matched safely to existing history.
  ambiguousSeries(
    'The change cannot be matched safely to existing history.',
    'تطبیق ایمن این تغییر با سوابق موجود ممکن نیست.',
  ),

  /// Check the named timezone and supported dates.
  zoneSeries(
    'Check the named timezone and supported dates.',
    'نام منطقهٔ زمانی و تاریخ‌های پشتیبانی‌شده را بررسی کنید.',
  ),

  /// This change exceeds the scheduling work limit.
  budgetSeries(
    'This change exceeds the scheduling work limit.',
    'حجم این تغییر از حد پشتیبانی‌شده بیشتر است.',
  ),

  /// Could not complete the series edit. Reload before trying again.
  failedSeries(
    'Could not complete the series edit. Reload before trying again.',
    'ویرایش سری انجام نشد. پیش از تلاش دوباره، سری را بارگیری کنید.',
  ),

  /// Occurrence details.
  details('Occurrence details', 'جزئیات رخداد'),

  /// Profile changed. Close this editor and reopen the occurrence.
  occProfile(
    'Profile changed. Close this editor and reopen the occurrence.',
    'نمایه تغییر کرد. ویرایشگر را ببندید و رخداد را دوباره باز کنید.',
  ),

  /// Skipped · Last stored placement.
  skippedPlacement(
    'Skipped · Last stored placement',
    'ردشده · آخرین زمان‌بندی ثبت‌شده',
  ),

  /// Effective placement.
  effectivePlacement('Effective placement', 'زمان‌بندی فعلی'),

  /// Moved occurrence.
  moved('Moved occurrence', 'رخداد جابه‌جاشده'),

  /// This occurrence is no longer skipped. Close to refresh recovery.
  noLongerSkipped(
    'This occurrence is no longer skipped. Close to refresh recovery.',
    'این رخداد دیگر ردشده نیست. صفحه را ببندید و فهرست را دوباره باز کنید.',
  ),

  /// Historical or activity-linked occurrence: placement read-only.
  readOnly(
    'Historical or activity-linked occurrence: placement read-only.',
    'زمان رخدادهای گذشته یا دارای فعالیت ثبت‌شده قابل ویرایش نیست.',
  ),

  /// Saving change.
  savingChange('Saving change', 'در حال ذخیرهٔ تغییر'),

  /// Loading occurrence.
  loadingOccurrence('Loading occurrence', 'در حال بارگیری رخداد'),

  /// Reload occurrence.
  reloadOccurrence('Reload occurrence', 'بارگیری دوبارهٔ رخداد'),

  /// Reload display mode.
  reloadMode('Reload display mode', 'بارگیری دوبارهٔ حالت نمایش'),

  /// Occurrence change saved.
  occSaved('Occurrence change saved.', 'تغییر رخداد ذخیره شد.'),

  /// Move this occurrence.
  move('Move this occurrence', 'جابه‌جایی این رخداد'),

  /// Skip this occurrence.
  skip('Skip this occurrence', 'رد کردن این رخداد'),

  /// Restore occurrence.
  restore('Restore occurrence', 'بازگرداندن رخداد'),

  /// Schedule edits do not change recorded work, completion or goal progress.
  retainWork(
    'Schedule edits do not change recorded work, completion or goal progress.',
    'ویرایش برنامه فعالیت ثبت‌شده، وضعیت انجام یا پیشرفت هدف را تغییر نمی‌دهد.',
  ),

  /// Move destination.
  moveDestination('Move destination', 'مقصد جابه‌جایی'),

  /// Follow device zone.
  followZone('Follow device zone', 'پیروی از منطقهٔ زمانی دستگاه'),

  /// Review move.
  reviewMove('Review move', 'بازبینی جابه‌جایی'),

  /// This occurrence will be hidden from the normal agenda. Its original identity and recurrence count remain unchanged. Restoration is subject to historical protection.
  skipHelp(
    'This occurrence will be hidden from the normal agenda. Its original identity and recurrence count remain unchanged. Restoration is subject to historical protection.',
    'این رخداد از برنامهٔ عادی پنهان می‌شود. شناسه و شمار تکرار آن حفظ می‌شود. بازگردانی تابع محافظت از سوابق است.',
  ),

  /// The active exception will be removed. The applicable base rule determines the restored placement, which may differ from the last stored placement.
  restoreHelp(
    'The active exception will be removed. The applicable base rule determines the restored placement, which may differ from the last stored placement.',
    'استثنای فعال حذف می‌شود. زمان رخداد طبق قاعدهٔ اصلی تعیین می‌شود و ممکن است با آخرین زمان ثبت‌شده فرق کند.',
  ),

  /// Only this occurrence is affected.
  onlyOccurrence(
    'Only this occurrence is affected.',
    'تغییر فقط بر همین رخداد اعمال می‌شود.',
  ),

  /// Cancel change.
  cancelChange('Cancel change', 'انصراف از تغییر'),

  /// Confirm change.
  confirmChange('Confirm change', 'تأیید تغییر'),

  /// Reload, then correct the destination before confirming again.
  invalidOccurrence(
    'Reload, then correct the destination before confirming again.',
    'دوباره بارگیری کنید، سپس مقصد را اصلاح و تأیید کنید.',
  ),

  /// The occurrence may no longer be available. Reload or close the editor.
  missingOccurrence(
    'The occurrence may no longer be available. Reload or close the editor.',
    'ممکن است رخداد دیگر در دسترس نباشد. دوباره بارگیری کنید یا ویرایشگر را ببندید.',
  ),

  /// Reload to obtain current edit tokens. Your move input is retained.
  staleOccurrence(
    'Reload to obtain current edit tokens. Your move input is retained.',
    'رخداد را دوباره بارگیری کنید. اطلاعات جابه‌جایی حفظ می‌شود.',
  ),

  /// Historical or activity-linked records cannot be changed.
  protectedOccurrence(
    'Historical or activity-linked records cannot be changed.',
    'سوابق گذشته یا دارای فعالیت ثبت‌شده قابل تغییر نیستند.',
  ),

  /// The occurrence cannot be safely matched to an editable slot.
  ambiguousOccurrence(
    'The occurrence cannot be safely matched to an editable slot.',
    'تطبیق ایمن رخداد با یک نوبت قابل ویرایش ممکن نیست.',
  ),

  /// Check the destination zone and supported temporal coverage after reloading.
  zoneOccurrence(
    'Check the destination zone and supported temporal coverage after reloading.',
    'پس از بارگیری دوباره، منطقهٔ زمانی و تاریخ مقصد را بررسی کنید.',
  ),

  /// This change exceeds the supported scheduling work limit.
  budgetOccurrence(
    'This change exceeds the supported scheduling work limit.',
    'حجم این تغییر از حد پشتیبانی‌شده بیشتر است.',
  ),

  /// Skipped occurrences.
  skipped('Skipped occurrences', 'رخدادهای ردشده');

  /// Pairs copy without depending on the calendar or display mode.
  const ScheduleText(this.english, this.persian);

  /// English copy used for the default application locale.
  final String english;

  /// Persian copy used for the Persian application locale.
  final String persian;

  /// Resolves the text at render time so open drafts survive locale changes.
  String of(BuildContext context) => scheduleCopy(context, english, persian);
}

/// Selects localized scheduling copy independently of calendar choice.
String scheduleCopy(BuildContext context, String english, String persian) =>
    Localizations.localeOf(context).languageCode == 'fa' ? persian : english;

/// Labels a rule or display calendar without inferring it from the UI language.
String scheduleCalendarName(BuildContext context, ScheduleCalendar calendar) =>
    scheduleCopy(
      context,
      calendarLabel(calendar),
      calendar == ScheduleCalendar.gregorian ? 'میلادی' : 'جلالی',
    );

/// Formats a civil coordinate for display only, leaving editable input intact.
String scheduleDateLabel(
  BuildContext context,
  CivilDate date,
  ScheduleCalendar calendar,
) => '${date.coordinate} (${scheduleCalendarName(context, calendar)})';

/// Renders a persisted placement in the display calendar and local time.
/// Floating days remain civil ordinals. Each timed endpoint derives its own
/// local day, which preserves ranges ending on a different civil date.
String schedulePlacementLabel(
  BuildContext context,
  ScheduleOccurrence row,
  ScheduleCalendar preferred,
) {
  /// Jalali coverage is bounded. An out-of-range day still has a Gregorian date.
  String date(int day) {
    final calendar =
        day >= preferred.firstDayNumber && day <= preferred.lastDayNumber
        ? preferred
        : ScheduleCalendar.gregorian;
    return scheduleDateLabel(
      context,
      calendar.dateFromDayNumber(day),
      calendar,
    );
  }

  /// Derives the display day from the local instant, never from nominal intent.
  String local(DateTime instant) {
    final value = instant.toLocal();
    final day = CivilDate(
      value.year,
      value.month,
      value.day,
    ).dayNumber(ScheduleCalendar.gregorian);
    return '${date(day)} ${TimeOfDay.fromDateTime(value).format(context)}';
  }

  final placement = row.placement;
  final start = placement.startsAt;
  if (start == null) {
    return '${date(placement.civilDay!)} · ${ScheduleText.dateOnly.of(context)}';
  }
  final end = placement.endsAt;
  final timing = end == null || end == start
      ? local(start)
      : '${local(start)} – ${local(end)}';
  return '$timing · ${scheduleCopy(context, 'Device local time', 'زمان محلی دستگاه')}';
}

/// Labels recurrence presets while keeping enum identifiers out of the UI.
String scheduleRecurrenceName(
  BuildContext context,
  RecurrenceFrequency? value,
) => scheduleCopy(context, recurrenceLabel(value), switch (value) {
  null => 'بدون تکرار',
  RecurrenceFrequency.daily => 'روزانه',
  RecurrenceFrequency.weekly => 'هفتگی',
  RecurrenceFrequency.monthly => 'ماهانه',
  RecurrenceFrequency.yearly => 'سالانه',
  RecurrenceFrequency.interval => 'فاصلهٔ سفارشی',
});

/// Labels units of a recurrence interval for the form and summary.
String scheduleUnitName(BuildContext context, RecurrenceStepUnit unit) =>
    scheduleCopy(context, unit.name, switch (unit) {
      RecurrenceStepUnit.minutes => 'دقیقه',
      RecurrenceStepUnit.hours => 'ساعت',
      RecurrenceStepUnit.days => 'روز',
      RecurrenceStepUnit.weeks => 'هفته',
      RecurrenceStepUnit.months => 'ماه',
      RecurrenceStepUnit.years => 'سال',
    });

/// Monday-first labels retain the domain's weekday numbering in both locales.
List<String> scheduleWeekdays(BuildContext context) =>
    Localizations.localeOf(context).languageCode == 'fa'
    ? const [
        'دوشنبه',
        'سه‌شنبه',
        'چهارشنبه',
        'پنجشنبه',
        'جمعه',
        'شنبه',
        'یکشنبه',
      ]
    : const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

/// Describes the proposed wall time and zone without projecting a UTC result.
String scheduleDestinationLabel(
  BuildContext context,
  ScheduleDestination value,
) => [
  scheduleDateLabel(context, value.date, value.calendar),
  _timingLabel(context, value.time),
].join(' · ');

/// Includes only the applicable timing fields, keeping zone IDs unchanged.
String _timingLabel(BuildContext context, ScheduleTime time) {
  if (time.minuteOfDay case final minute?) {
    return [
      [
        wallTimeLabel(minute),
        if (time.endMinute case final end?) '– ${wallTimeLabel(end)}',
        if (time.endsNextDay == true) '(${ScheduleText.nextDay.of(context)})',
      ].join(' '),
      if (time.zoneMode == ScheduleZoneMode.fixed)
        time.timezoneId!
      else
        ScheduleText.followZone.of(context),
    ].join(' · ');
  }
  return ScheduleText.dateOnly.of(context);
}

/// Summarizes persisted rule intent in the editor and task/subtask schedule list.
String scheduleRuleLabel(BuildContext context, RecurrenceRule rule) {
  if (Localizations.localeOf(context).languageCode != 'fa') {
    return describeSchedule(rule);
  }
  final frequency = rule.frequency;
  final unit =
      rule.intervalUnit ??
      switch (frequency) {
        RecurrenceFrequency.daily => RecurrenceStepUnit.days,
        RecurrenceFrequency.weekly => RecurrenceStepUnit.weeks,
        RecurrenceFrequency.monthly => RecurrenceStepUnit.months,
        RecurrenceFrequency.yearly => RecurrenceStepUnit.years,
        _ => null,
      };
  final weekdays = scheduleWeekdays(context);
  return [
    scheduleDateLabel(context, rule.anchor, rule.calendar),
    _timingLabel(context, rule.time),
    if (frequency == null || (rule.interval == 1 && rule.intervalUnit == null))
      scheduleRecurrenceName(context, frequency)
    else if (unit != null)
      'هر ${rule.interval} ${scheduleUnitName(context, unit)}',
    if (rule.weekdays.isNotEmpty)
      ([...rule.weekdays]..sort()).map((day) => weekdays[day - 1]).join('، '),
    if (rule.occurrenceLimit case final limit?) '$limit رخداد',
    if (rule.inclusiveEndDate case final until?) 'تا ${until.coordinate}',
    if (frequency != null &&
        rule.occurrenceLimit == null &&
        rule.inclusiveEndDate == null)
      ScheduleText.noEnd.of(context),
  ].join(' · ');
}

/// Translates input validation at the presentation boundary. Unknown domain
/// diagnostics receive general guidance in Persian rather than raw exceptions.
String? scheduleValidationText(BuildContext context, String? message) {
  if (message == null || Localizations.localeOf(context).languageCode != 'fa') {
    return message;
  }
  return switch (message) {
    'Use YYYY-MM-DD.' => 'تاریخ را به شکل سال-ماه-روز وارد کنید.',
    'Use a time from 00:00 to 23:59.' => 'زمانی بین ۰۰:۰۰ و ۲۳:۵۹ وارد کنید.',
    'Enter a positive whole number.' => 'یک عدد صحیح مثبت وارد کنید.',
    'Enter a named zone, such as Asia/Tehran.' =>
      'نام منطقهٔ زمانی مانند Asia/Tehran را وارد کنید.',
    'End date cannot precede the start date.' =>
      'تاریخ پایان نباید پیش از تاریخ شروع باشد.',
    'End must be after start. Select Next day for an overnight range.' =>
      'پایان باید پس از شروع باشد. برای بازهٔ شبانه، روز بعد را انتخاب کنید.',
    'Select at least one weekday in advanced options.' =>
      'در تنظیمات پیشرفته دست‌کم یک روز هفته را انتخاب کنید.',
    'Date-only schedules need an interval of days or longer.' =>
      'برای برنامهٔ بدون ساعت، فاصلهٔ تکرار باید روزانه یا طولانی‌تر باشد.',
    'Choose how to handle dates missing from a month.' =>
      'روش برخورد با تاریخ‌های ناموجود در ماه را انتخاب کنید.',
    'Invalid Gregorian date.' ||
    'Invalid Jalali date.' ||
    'Invalid civil date.' ||
    'Invalid civil month.' => 'تاریخ واردشده در تقویم انتخابی معتبر نیست.',
    'Unsupported Gregorian year.' ||
    'Unsupported Jalali year.' => 'سال واردشده خارج از محدودهٔ تقویم است.',
    _ => ScheduleText.checkFields.of(context),
  };
}

/// Names a field in the current locale while keeping the raw field key stable.
String scheduleFieldName(BuildContext context, ScheduleField field) =>
    scheduleCopy(context, field.label, switch (field) {
      ScheduleField.date => 'تاریخ',
      ScheduleField.start => 'زمان شروع',
      ScheduleField.end => 'زمان پایان',
      ScheduleField.step => 'فاصلهٔ تکرار',
      ScheduleField.count => 'تعداد رخدادها',
      ScheduleField.until => 'تاریخ پایان',
      ScheduleField.zone => 'نام منطقهٔ زمانی',
    });

/// Localizes persisted execution state without reclassifying its lifecycle.
String scheduleExecutionName(
  BuildContext context,
  ScheduledOccurrenceState state,
) => scheduleCopy(context, state.name, switch (state) {
  ScheduledOccurrenceState.planned => 'برنامه‌ریزی‌شده',
  ScheduledOccurrenceState.completed => 'انجام‌شده',
  ScheduledOccurrenceState.cancelled => 'لغوشده',
});
