import 'package:flutter/widgets.dart';

/// English and Persian reminder copy selected by Flutter's active locale.
enum ReminderText {
  /// Section heading.
  reminders('Reminders', 'یادآورها'),

  /// Empty portable configuration.
  empty('No reminders configured', 'یادآوری تنظیم نشده است'),

  /// Opens a definition form.
  add('Add reminder', 'افزودن یادآور'),

  /// Edits an existing definition.
  edit('Edit reminder', 'ویرایش یادآور'),

  /// Removes a definition from the draft.
  remove('Remove reminder', 'حذف یادآور'),

  /// Trigger choice label.
  trigger('Remind me', 'زمان یادآوری'),

  /// Start boundary.
  atStart('At start', 'هنگام شروع'),

  /// Offset from start.
  beforeStart('Before start', 'پیش از شروع'),

  /// End boundary.
  atEnd('At end', 'هنگام پایان'),

  /// Offset from end.
  beforeEnd('Before end', 'پیش از پایان'),

  /// Zoned time on a floating date.
  civilTime('At a local time', 'در ساعت محلی مشخص'),

  /// Wall time picker action.
  chooseTime('Choose time', 'انتخاب ساعت'),

  /// Elapsed offset input.
  minutes('Minutes before', 'چند دقیقه زودتر'),

  /// Singular elapsed unit in a trigger summary.
  minuteUnit('minute', 'دقیقه'),

  /// Plural elapsed unit in a trigger summary.
  minutesUnit('minutes', 'دقیقه'),

  /// Named zone input.
  timezone('Scheduling time zone', 'منطقهٔ زمانی یادآور'),

  /// Named zone input guidance.
  zoneHint('IANA name, e.g. Asia/Tehran', 'نام IANA، مانند Asia/Tehran'),

  /// Confirmation of an edit to the draft.
  apply('Apply', 'اعمال'),

  /// Dismisses a definition draft.
  cancel('Cancel', 'انصراف'),

  /// Saves occurrence intent.
  save('Save reminders', 'ذخیرهٔ یادآورها'),

  /// Opens a fresh read without a write.
  reload('Reload reminders', 'بارگیری دوبارهٔ یادآورها'),

  /// A persisted configuration was read successfully.
  saved(
    'Reminder settings saved on this device.',
    'تنظیمات یادآور در این دستگاه ذخیره شد.',
  ),

  /// Explains the status of an unsaved configuration.
  draft('Unsaved reminder settings', 'تنظیمات ذخیره‌نشدهٔ یادآور'),

  /// The saved intent is separate from calculated and platform state.
  intent('Saved reminder settings', 'تنظیمات ذخیره‌شدهٔ یادآور'),

  /// Relative schedule previews require an effective occurrence.
  schedulePreview(
    'Open an occurrence in the calendar to see its calculated reminder times.',
    'برای دیدن زمان محاسبه‌شدهٔ یادآورها، یک رخداد را در تقویم باز کنید.',
  ),

  /// Loading announcement.
  loading('Loading reminders', 'در حال بارگیری یادآورها'),

  /// A read was unsuccessful.
  loadFailed(
    'Could not load reminder settings. Reload to try again.',
    'بارگیری تنظیمات یادآور ممکن نشد. دوباره تلاش کنید.',
  ),

  /// Optional calendar intent indicators could not be read.
  markerFailed(
    'Reminder indicators could not be loaded.',
    'بارگیری نشانگرهای یادآور ممکن نشد.',
  ),

  /// A write failed or its old authority became stale.
  saveFailed(
    'Could not save reminder settings. Check the configuration or reopen the editor to refresh it.',
    'ذخیرهٔ تنظیمات یادآور ممکن نشد. تنظیمات را بررسی کنید یا ویرایشگر را دوباره باز کنید.',
  ),

  /// Rule and reminder failures are rolled back together in this workflow.
  scheduleFailed(
    'Could not save the schedule and reminders. Check their compatibility or reopen the editor if the schedule changed.',
    'ذخیرهٔ برنامه و یادآورها ممکن نشد. سازگاری آن‌ها را بررسی کنید یا در صورت تغییر برنامه، ویرایشگر را دوباره باز کنید.',
  ),

  /// Profile changed after entering the editor.
  profileChanged(
    'Profile changed. Reopen this editor.',
    'نمایه تغییر کرد. ویرایشگر را دوباره باز کنید.',
  ),

  /// A definition is already present in the draft.
  duplicate(
    'This reminder is already configured.',
    'این یادآور از قبل تنظیم شده است.',
  ),

  /// Invalid elapsed offset.
  invalidOffset(
    'Enter a supported positive whole number of minutes.',
    'تعداد دقیقه را به‌صورت عدد صحیح مثبت در محدودهٔ مجاز وارد کنید.',
  ),

  /// Missing or unavailable named zone.
  invalidZone(
    'Enter a supported named time zone and choose a time.',
    'یک منطقهٔ زمانی معتبر وارد کنید و ساعت را انتخاب کنید.',
  ),

  /// Existing values are incompatible with a newly selected schedule shape.
  incompatible(
    'Edit or remove reminders that do not match this schedule’s timing.',
    'یادآورهایی را که با زمان‌بندی فعلی سازگار نیستند ویرایش یا حذف کنید.',
  ),

  /// The form stores the complete replacement rather than merging lists.
  needsReplacement(
    'Add at least one reminder, or choose the option to disable reminders.',
    'دست‌کم یک یادآور اضافه کنید یا گزینهٔ غیرفعال‌کردن یادآورها را انتخاب کنید.',
  ),

  /// Override control heading.
  mode('Reminder settings for this occurrence', 'تنظیمات یادآور این رخداد'),

  /// Inherit mode.
  inherit('Use schedule reminders', 'استفاده از یادآورهای برنامه'),

  /// Disable mode.
  disable('Disable all reminders', 'غیرفعال‌کردن همهٔ یادآورها'),

  /// Replace mode.
  replace('Use custom reminders', 'استفاده از یادآورهای اختصاصی'),

  /// Read-only occurrence.
  readOnly(
    'Reminder settings are read-only for this occurrence.',
    'تنظیمات یادآور این رخداد قابل ویرایش نیست.',
  ),

  /// Marker for a configured inherited reminder.
  inherited('Inherited reminders', 'یادآورهای برگرفته از برنامه'),

  /// Marker for a customized occurrence.
  customized('Custom reminders', 'یادآورهای اختصاصی'),

  /// Marker for a disabled occurrence.
  disabled(
    'Reminders disabled for this occurrence',
    'یادآورهای این رخداد غیرفعال‌اند',
  ),

  /// Heading for the calculated instant, before platform reconciliation.
  calculated('Calculated trigger', 'زمان محاسبه‌شدهٔ یادآوری'),

  /// Trigger lies in the rolling horizon and may be ranked for installation.
  eligible('Eligible for scheduling', 'واجد شرایط زمان‌بندی'),

  /// Occurrence cannot currently contribute requests.
  ineligible(
    'This occurrence is ineligible for scheduling.',
    'این رخداد در حال حاضر واجد شرایط زمان‌بندی نیست.',
  ),

  /// An expired trigger cannot be installed.
  expired('This trigger time has passed.', 'زمان این یادآور گذشته است.'),

  /// Trigger is outside the installation horizon.
  outside('Outside the next 24 hours', 'خارج از بازهٔ ۲۴ ساعت آینده'),

  /// A preview has no supported instant or zoned display.
  previewFailed(
    'Could not calculate this trigger in its scheduling time zone.',
    'محاسبهٔ زمان این یادآور در منطقهٔ زمانی آن ممکن نشد.',
  ),

  /// Distinguishes effective occurrence date from trigger date.
  effectiveDate('Effective occurrence date', 'تاریخ فعلی رخداد'),

  /// Explicit fallback when a date cannot be displayed in Jalali.
  gregorian('Gregorian', 'میلادی'),

  /// Advanced operational disclosure.
  device('Notification status on this device', 'وضعیت اعلان‌ها در این دستگاه'),

  /// Ordinary notification access is blocked.
  blocked(
    'Notifications are blocked. Allow notifications on this device to schedule reminders.',
    'اعلان‌ها مسدود هستند. برای زمان‌بندی یادآورها، اعلان‌ها را در این دستگاه مجاز کنید.',
  ),

  /// Exact permission is currently authorized.
  exact('Exact scheduling is available.', 'زمان‌بندی دقیق در دسترس است.'),

  /// Fallback capability and its effect.
  approximate(
    'Approximate scheduling is available. Notifications may arrive late.',
    'زمان‌بندی تقریبی در دسترس است. ممکن است اعلان‌ها با تأخیر برسند.',
  ),

  /// Platform adapter is unavailable.
  unsupported(
    'Notification scheduling is unavailable on this device. You can still save reminder settings.',
    'زمان‌بندی اعلان در این دستگاه در دسترس نیست. همچنان می‌توانید تنظیمات یادآور را ذخیره کنید.',
  ),

  /// Windows-specific intentional limitation.
  windows(
    'Windows notification scheduling is currently unavailable.',
    'زمان‌بندی اعلان‌ها در ویندوز فعلاً در دسترس نیست.',
  ),

  /// Reconciliation has yet to complete.
  pending(
    'Checking and updating scheduled notifications…',
    'در حال بررسی و به‌روزرسانی اعلان‌های زمان‌بندی‌شده…',
  ),

  /// Aggregate accepted exact requests.
  exactRequests('Exact requests accepted', 'درخواست‌های دقیق پذیرفته‌شده'),

  /// Aggregate accepted approximate requests.
  approximateRequests(
    'Approximate requests accepted',
    'درخواست‌های تقریبی پذیرفته‌شده',
  ),

  /// Aggregate triggers outside window or capacity.
  outsideRequests(
    'Outside the scheduling window or capacity',
    'خارج از بازه یا ظرفیت زمان‌بندی',
  ),

  /// Aggregate acceptance is not evidence that a specific reminder fired.
  deviceEvidence(
    'These totals cover this profile. Acceptance by the device does not confirm delivery.',
    'این آمار مربوط به این نمایه است. پذیرش درخواست در دستگاه به معنای تحویل اعلان نیست.',
  ),

  /// Reports a failed or partial platform reconciliation.
  failed(
    'Could not finish updating notifications. Saved settings are still available.',
    'به‌روزرسانی اعلان‌ها کامل نشد. تنظیمات ذخیره‌شده همچنان در دسترس‌اند.',
  ),

  /// User-initiated retry of reconciliation.
  retry('Retry notification update', 'تلاش دوباره برای به‌روزرسانی اعلان‌ها'),

  /// User-initiated ordinary permission action.
  allow('Allow notifications', 'اجازهٔ نمایش اعلان‌ها'),

  /// User-initiated launch of app notification settings.
  settings('Open notification settings', 'بازکردن تنظیمات اعلان‌ها'),

  /// User-initiated exact permission action.
  allowExact('Allow exact scheduling', 'اجازهٔ زمان‌بندی دقیق'),

  /// Essential limits visible in both display modes.
  limits(
    'Up to 64 reminders can be scheduled for the next 24 hours. Open the app to refresh them. Expired reminders are not rescheduled.',
    'حداکثر ۶۴ یادآور برای ۲۴ ساعت آینده زمان‌بندی می‌شود. برای به‌روزرسانی، برنامه را باز کنید. یادآورهای گذشته دوباره زمان‌بندی نمی‌شوند.',
  ),

  /// Closed-app risks visible in both display modes.
  closed(
    'After a reboot or force-stop, reopen the app. Keeping it closed can leave later reminders unscheduled.',
    'پس از راه‌اندازی دوبارهٔ دستگاه یا توقف اجباری، برنامه را باز کنید. اگر برنامه بسته بماند، ممکن است یادآورهای بعدی زمان‌بندی نشوند.',
  ),

  /// More precise lifecycle detail in Advanced mode.
  refresh(
    'The app refreshes reminders on startup and resume, and every 15 minutes while in the foreground.',
    'یادآورها هنگام بازکردن یا بازگشت به برنامه و هر ۱۵ دقیقه در زمان استفاده از برنامه به‌روزرسانی می‌شوند.',
  );

  /// Supplies both translations for a single meaning.
  const ReminderText(this.english, this.persian);

  /// English copy used in the default locale.
  final String english;

  /// Persian copy used in the Persian locale.
  final String persian;

  /// Localized copy for the current widget tree.
  String of(BuildContext context) =>
      Localizations.localeOf(context).languageCode == 'fa' ? persian : english;
}
