import 'package:material_ui/material_ui.dart';

import 'recovery_access.dart';
import 'recovery_contracts.dart';
import 'recovery_cubit.dart';

/// Bilingual recovery copy shared by the root startup shell and recovery scene.
/// Material supplies the matching direction, number/date formats and controls.
enum RecoveryText {
  /// Entry point and route title.
  title('Backup & restore', 'پشتیبان‌گیری و بازیابی'),

  /// Onboarding entry point before a local profile exists.
  restore('Restore from backup', 'بازیابی از نسخهٔ پشتیبان'),

  /// Installation-wide export action.
  export('Create encrypted backup', 'ایجاد نسخهٔ پشتیبان رمزگذاری‌شده'),

  /// Overview heading.
  overview('Protect your local data', 'از داده‌های محلی خود محافظت کنید'),

  /// Scope panel heading.
  contents('What the backup includes', 'محتوای نسخهٔ پشتیبان'),

  /// Replacement information panel heading.
  beforeRestore('Before you restore', 'پیش از بازیابی'),

  /// Approved scope of a portable archive.
  scope(
    'A backup includes all local profiles and portable records on this installation, including tasks, schedules, time history, goals, and reminder settings.',
    'نسخهٔ پشتیبان همهٔ نمایه‌های محلی و سوابق قابل انتقال این نصب، از جمله کارها، برنامه‌ها، سابقهٔ زمان، هدف‌ها و تنظیمات یادآور را در بر می‌گیرد.',
  ),

  /// Device-local and derived information excluded from the archive.
  exclusions(
    'Device preferences, avatar files, stored secrets, and the device’s scheduled notifications stay out of the backup.',
    'ترجیحات دستگاه، فایل‌های تصویر نمایه، اطلاعات محرمانهٔ ذخیره‌شده و اعلان‌های زمان‌بندی‌شدهٔ دستگاه در نسخهٔ پشتیبان قرار نمی‌گیرند.',
  ),

  /// Review policy before choosing a file.
  replacement(
    'Restoring into an existing installation replaces every local profile and portable record. You can review the backup and save a separate copy of your current data first.',
    'بازیابی در یک نصب موجود، همهٔ نمایه‌های محلی و سوابق قابل انتقال را جایگزین می‌کند. ابتدا می‌توانید نسخهٔ پشتیبان را بررسی کنید و جداگانه از داده‌های فعلی خود پشتیبان بگیرید.',
  ),

  /// Onboarding recovery context.
  freshIntro(
    'Restore your profiles and portable records from an encrypted backup before creating a new profile.',
    'پیش از ساخت نمایهٔ جدید، نمایه‌ها و سوابق قابل انتقال خود را از نسخهٔ پشتیبان رمزگذاری‌شده بازیابی کنید.',
  ),

  /// Label for the explicitly isolated engineering configuration.
  evaluation(
    'Recovery evaluation · Use synthetic data only. This archive format is provisional.',
    'ارزیابی بازیابی · فقط از داده‌های آزمایشی استفاده کنید. قالب این نسخهٔ پشتیبان موقت است.',
  ),

  /// Default native release gate.
  gated(
    'Portable backup and restore are awaiting release approval and are unavailable in this build.',
    'پشتیبان‌گیری و بازیابی قابل انتقال در انتظار تأیید انتشار است و در این نسخه در دسترس نیست.',
  ),

  /// Unsupported platform or native ownership boundary.
  unsupported(
    'Portable backup and restore are unavailable on this device or installation.',
    'پشتیبان‌گیری و بازیابی قابل انتقال در این دستگاه یا نصب در دسترس نیست.',
  ),

  /// Opening local storage.
  opening('Opening local storage…', 'در حال باز کردن فضای ذخیره‌سازی محلی…'),

  /// Opening failed before dependencies were exposed.
  storageTitle('Local storage', 'فضای ذخیره‌سازی محلی'),

  /// Safe startup failure statement without raw diagnostics.
  storageFailed(
    'Unable to open local storage. Your data has not been reset.',
    'فضای ذخیره‌سازی محلی باز نشد. داده‌های شما بازنشانی نشده‌اند.',
  ),

  /// Safe guidance independent of the current route graph.
  storageHelp(
    'If you have a valid encrypted backup and its password, use Restore from backup in a separate clean installation or on another supported device where recovery is available.',
    'اگر نسخهٔ پشتیبان رمزگذاری‌شدهٔ معتبر و رمز آن را دارید، در یک نصب جداگانه و تازه یا روی دستگاه پشتیبانی‌شدهٔ دیگری که بازیابی در آن فعال است، «بازیابی از نسخهٔ پشتیبان» را انتخاب کنید.',
  ),

  /// A damaged store does not expose a restore destination.
  storageKeep(
    'Keep this installation and its files intact. Try opening storage again after closing any other Zamaan window using this installation.',
    'این نصب و فایل‌های آن را دست‌نخورده نگه دارید. پنجره‌های دیگر زمان را که از این نصب استفاده می‌کنند ببندید و دوباره برای باز کردن فضای ذخیره‌سازی تلاش کنید.',
  ),

  /// Retry a safe operation.
  retry('Retry', 'تلاش دوباره'),

  /// Password entry field label.
  password('Password', 'رمز عبور'),

  /// Exact-match confirmation field label.
  passwordAgain('Confirm password', 'تکرار رمز عبور'),

  /// Backup password responsibility.
  passwordHelp(
    'Keep the password somewhere safe. Zamaan cannot recover a forgotten password.',
    'رمز را در جای امنی نگه دارید. زمان نمی‌تواند رمز فراموش‌شده را بازیابی کند.',
  ),

  /// Restore picker ordering and one-shot input.
  restorePasswordHelp(
    'Enter the backup’s original password, then choose its file. The file is read once and checked before any data is shown.',
    'رمز اصلی نسخهٔ پشتیبان را وارد کنید و سپس فایل آن را انتخاب کنید. فایل یک بار خوانده می‌شود و پیش از نمایش داده‌ها بررسی خواهد شد.',
  ),

  /// Exact password handling and clipboard behavior.
  exactPassword(
    'Enter the password exactly, including spaces. Paste password uses the clipboard contents as entered.',
    'رمز را دقیقاً همان‌طور که هست، با فاصله‌ها، وارد کنید. گزینهٔ جای‌گذاری، محتوای حافظهٔ موقت را عیناً وارد می‌کند.',
  ),

  /// An explicit read from the clipboard preserves even Unicode line breaks.
  pastePassword('Paste password', 'جای‌گذاری رمز'),

  /// Discards an explicitly pasted value before editing again.
  clearPassword('Clear pasted password', 'پاک کردن رمز جای‌گذاری‌شده'),

  /// Safe error when the system has no accessible clipboard text.
  clipboardUnavailable(
    'No password text was available to paste.',
    'متنی برای جای‌گذاری رمز در دسترس نبود.',
  ),

  /// Password input required.
  passwordEmpty('Enter a password.', 'رمز عبور را وارد کنید.'),

  /// Passwords are compared as entered.
  passwordMismatch(
    'The passwords must match exactly.',
    'دو رمز باید دقیقاً یکسان باشند.',
  ),

  /// Provisional UTF-8 limit, derived from the engine budget.
  passwordLimit(
    'This password exceeds the evaluation build’s UTF-8 size limit.',
    'اندازهٔ این رمز در کدگذاری UTF-8 از حد نسخهٔ ارزیابی بیشتر است.',
  ),

  /// Exact invalid Unicode remains a typed form error.
  passwordInvalid(
    'This password contains invalid Unicode.',
    'رمز حاوی نویسهٔ نامعتبر یونیکد است.',
  ),

  /// Deliberate exposure of one field.
  showPassword('Show password', 'نمایش رمز عبور'),

  /// Re-obscuring one field.
  hidePassword('Hide password', 'پنهان کردن رمز عبور'),

  /// Opens the scoped source chooser.
  chooseFile('Choose backup file', 'انتخاب فایل پشتیبان'),

  /// Windows create-only destination guidance.
  newFile(
    'Choose a destination for a new file. Existing backup files are preserved.',
    'مقصدی برای یک فایل جدید انتخاب کنید. فایل‌های پشتیبان موجود حفظ می‌شوند.',
  ),

  /// Navigates to final scope once available.
  continueAction('Continue', 'ادامه'),

  /// Goes to the previous recovery step.
  back('Back', 'بازگشت'),

  /// Dismisses the scene.
  close('Close', 'بستن'),

  /// Dismisses a picker or requests cancellation.
  cancel('Cancel', 'لغو'),

  /// The boundary still owns the request after cancellation.
  cancelling(
    'Waiting for the operation to finish safely…',
    'در انتظار پایان ایمن عملیات…',
  ),

  /// Real engine export work before picking a location.
  encrypting(
    'Checking and encrypting the backup…',
    'در حال بررسی و رمزگذاری نسخهٔ پشتیبان…',
  ),

  /// Picker and verified publication are owned together.
  publishing(
    'Choose where to save the encrypted backup…',
    'محل ذخیرهٔ نسخهٔ پشتیبان رمزگذاری‌شده را انتخاب کنید…',
  ),

  /// Native selection and input stream.
  reading(
    'Choose the encrypted backup to read…',
    'نسخهٔ پشتیبان رمزگذاری‌شده را برای خواندن انتخاب کنید…',
  ),

  /// Authenticated read data is checked in a worker.
  validating(
    'Authenticating and validating the backup…',
    'در حال احراز اصالت و اعتبارسنجی نسخهٔ پشتیبان…',
  ),

  /// Current store is being captured for review.
  reviewing('Reviewing the current installation…', 'در حال بررسی نصب فعلی…'),

  /// Transaction/verification and graph rebuilding are in progress.
  restoring(
    'Restoring and verifying local data…',
    'در حال بازیابی و بررسی داده‌های محلی…',
  ),

  /// A lost acknowledgement is being resolved without replay.
  resolving(
    'Reopening and verifying local storage…',
    'در حال باز کردن دوباره و بررسی فضای ذخیره‌سازی محلی…',
  ),

  /// Independent device reminder pass.
  reconciling('Checking reminder delivery…', 'در حال بررسی ارسال یادآورها…'),

  /// Candidate summary heading.
  checked('Validated backup', 'نسخهٔ پشتیبان تأییدشده'),

  /// Authenticated time is provided for context.
  capturedAt(
    'Capture time (UTC, for reference)',
    'زمان تهیهٔ نسخه (زمان جهانی، برای اطلاع)',
  ),

  /// Authenticated row and profile counts.
  profiles('Profiles in the backup', 'نمایه‌ها در نسخهٔ پشتیبان'),

  /// Count of portable rows only.
  records('Portable records', 'سوابق قابل انتقال'),

  /// Count used in the destination scope review.
  destination('Profiles in this installation', 'نمایه‌ها در این نصب'),

  /// Stored zone identifiers that cannot resolve on this installation.
  zones('Unavailable time zones', 'منطقه‌های زمانی در دسترس نیستند'),

  /// Behaviour for unavailable zone identifiers.
  zonesHelp(
    'Saved schedule history is preserved. Schedules that require an unavailable time zone may need attention after restore.',
    'سابقهٔ ذخیره‌شدهٔ برنامه‌ها حفظ می‌شود. پس از بازیابی، برنامه‌هایی که به منطقهٔ زمانی در دسترس‌نبوده نیاز دارند ممکن است به بررسی نیاز داشته باشند.',
  ),

  /// Authenticated archived selection label.
  sourceProfile(
    'Selected profile in the backup',
    'نمایهٔ انتخاب‌شده در نسخهٔ پشتیبان',
  ),

  /// Source backup omitted selection.
  noSelection('No saved selection', 'انتخابی ذخیره نشده است'),

  /// Profile opened after restoration.
  landing(
    'Profile to open after restore',
    'نمایه‌ای که پس از بازیابی باز می‌شود',
  ),

  /// Opens only a list of authenticated candidates.
  chooseProfile('Choose landing profile', 'انتخاب نمایه برای باز کردن'),

  /// The landing ID changes selection only.
  keepProfiles(
    'Every profile in the backup will be restored.',
    'همهٔ نمایه‌های نسخهٔ پشتیبان بازیابی می‌شوند.',
  ),

  /// Fallback for blank imported names; number distinguishes choices locally.
  unnamed('Unnamed profile', 'نمایهٔ بی‌نام'),

  /// Optional independent pre-replacement copy.
  safety('Destination safety backup', 'پشتیبان احتیاطی از داده‌های فعلی'),

  /// Safety backup scope and independent password.
  safetyHelp(
    'You can save a separate encrypted backup of this installation before replacement. Choose and confirm its own password.',
    'پیش از جایگزینی می‌توانید از این نصب یک نسخهٔ پشتیبان رمزگذاری‌شدهٔ جداگانه تهیه کنید. برای آن رمز جداگانه‌ای انتخاب و تأیید کنید.',
  ),

  /// A verified file exists but cannot recover all current destination data.
  safetyOutdated(
    'The safety backup was saved and verified. It does not include newer destination changes.',
    'پشتیبان احتیاطی ذخیره و تأیید شد. تغییرات جدیدترِ داده‌های مقصد در آن وجود ندارد.',
  ),

  /// Continues only after a deliberate choice if the current data lacks a copy.
  waiveSafety('Continue without a safety backup', 'ادامه بدون پشتیبان احتیاطی'),

  /// Replaces all existing local profiles and records.
  replace('Replace all local data', 'جایگزینی همهٔ داده‌های محلی'),

  /// The last point before local data replacement.
  replaceHelp(
    'This replaces all current local profiles and portable records, including changes made since the backup was created. Unsaved drafts in this installation may be discarded.',
    'با این کار همهٔ نمایه‌های محلی و سوابق قابل انتقال فعلی، از جمله تغییرات پس از تهیهٔ نسخهٔ پشتیبان، جایگزین می‌شوند. پیش‌نویس‌های ذخیره‌نشده در این نصب ممکن است از دست بروند.',
  ),

  /// Fresh-store final consent.
  restoreFresh('Restore into this installation', 'بازیابی در این نصب'),

  /// Fresh-store confirmation has different consequences.
  freshHelp(
    'Restore every profile and portable record from this backup and open the selected profile. Any unsaved onboarding draft may be discarded.',
    'همهٔ نمایه‌ها و سوابق قابل انتقال این نسخه بازیابی می‌شوند و نمایهٔ انتخاب‌شده باز می‌شود. پیش‌نویس ذخیره‌نشدهٔ راه‌اندازی ممکن است از دست برود.',
  ),

  /// The active profile's ordinary timer controls.
  timerHeading('Running timer', 'زمان‌سنج در حال اجرا'),

  /// Explanation of the all-profile timer block.
  timerBlocked(
    'A timer is running or has an open interval. Pause or stop it through the normal timer controls before retrying.',
    'یک زمان‌سنج در حال اجراست یا بازه‌ای باز دارد. پیش از تلاش دوباره، با کنترل‌های عادی زمان‌سنج آن را مکث یا متوقف کنید.',
  ),

  /// An authenticated input with a running timer is ineligible for restore.
  sourceTimer(
    'This backup contains a running timer or open interval. Choose another backup.',
    'این نسخهٔ پشتیبان زمان‌سنج در حال اجرا یا بازهٔ باز دارد. نسخهٔ پشتیبان دیگری انتخاب کنید.',
  ),

  /// The current profile's ordinary workflow cannot act on the blocker.
  timerInaccessible(
    'The running interval could not be resolved from this profile. Recovery remains blocked until it is safely paused or stopped.',
    'بازهٔ باز از این نمایه قابل رسیدگی نیست. بازیابی تا زمانی که زمان‌سنج به‌طور ایمن مکث یا متوقف شود، مسدود می‌ماند.',
  ),

  /// Explicit ordinary pause command.
  pause('Pause timer', 'مکث زمان‌سنج'),

  /// Explicit ordinary stop command.
  stop('Stop timer', 'توقف زمان‌سنج'),

  /// Status after the ordinary workflow verifies the command.
  timerResolved(
    'The timer change was saved. You can retry recovery.',
    'تغییر زمان‌سنج ذخیره شد. می‌توانید دوباره برای بازیابی تلاش کنید.',
  ),

  /// Refreshes the current destination review.
  reviewAgain('Review this installation again', 'بررسی دوبارهٔ این نصب'),

  /// Resolves storage independently of restore.
  verifyStorage('Verify local storage', 'بررسی فضای ذخیره‌سازی محلی'),

  /// Local data is verified after an acknowledgement was lost.
  resolved(
    'Local storage is verified and the current workspace can open. The previous replacement result could not be confirmed.',
    'فضای ذخیره‌سازی محلی بررسی شد و محیط کار فعلی قابل باز کردن است. نتیجهٔ جایگزینی پیشین قابل تأیید نبود.',
  ),

  /// Exit to the new committed workspace.
  openWorkspace('Open workspace', 'باز کردن محیط کار'),

  /// Return to the recovery overview after an outcome.
  options('Back to backup & restore', 'بازگشت به پشتیبان‌گیری و بازیابی'),

  /// Independent retry action.
  retryReminders('Retry reminders', 'تلاش دوباره برای یادآورها'),

  /// Windows delivery limitation independently of archive restoration.
  windowsReminders(
    'Windows reminder delivery is unavailable. Restored reminder settings are preserved.',
    'ارسال یادآور در ویندوز در دسترس نیست. تنظیمات یادآور بازیابی‌شده حفظ شده‌اند.',
  ),

  /// Reminder reconciliation was verified.
  remindersReady(
    'Reminder reconciliation completed.',
    'هماهنگ‌سازی یادآورها تکمیل شد.',
  ),

  /// Pending state after a reminder retry on a delivery-capable platform.
  remindersPending(
    'Reminder reconciliation is still pending. You can retry without restoring the data again.',
    'هماهنگ‌سازی یادآورها همچنان در انتظار است. می‌توانید بدون بازیابی دوبارهٔ داده‌ها تلاش کنید.',
  ),

  /// Review or preparation succeeded.
  ready('Ready to continue.', 'آمادهٔ ادامه است.'),

  /// Only a verified export reaches this copy.
  exported(
    'Encrypted backup saved and verified.',
    'نسخهٔ پشتیبان رمزگذاری‌شده ذخیره و تأیید شد.',
  ),

  /// Acknowledged cancellation.
  cancelled('Operation cancelled.', 'عملیات لغو شد.'),

  /// Archive or store has no portable profile.
  noProfiles(
    'A portable backup must contain at least one profile.',
    'نسخهٔ پشتیبان قابل انتقال باید دست‌کم یک نمایه داشته باشد.',
  ),

  /// Semantically invalid file.
  invalid(
    'This file is not a valid Zamaan backup.',
    'این فایل نسخهٔ پشتیبان معتبر زمان نیست.',
  ),

  /// Unknown or incompatible format.
  incompatible(
    'This backup version is incompatible with this build.',
    'نسخهٔ این فایل پشتیبان با این نسخهٔ برنامه سازگار نیست.',
  ),

  /// Authentication failure may have more than one cause.
  authentication(
    'The backup could not be authenticated. Check the original password and the file.',
    'اصالت نسخهٔ پشتیبان تأیید نشد. رمز اصلی و فایل را بررسی کنید.',
  ),

  /// Provisional capacity bound.
  limit(
    'This operation exceeds the evaluation build’s supported size or capacity.',
    'اندازه یا حجم این عملیات از ظرفیت پشتیبانی‌شده در نسخهٔ ارزیابی بیشتر است.',
  ),

  /// Picker/read error.
  readFailed(
    'The backup file could not be opened or read. Check access and choose the file again.',
    'فایل پشتیبان باز یا خوانده نشد. دسترسی را بررسی کنید و فایل را دوباره انتخاب کنید.',
  ),

  /// Publication failure.
  writeFailed(
    'The encrypted backup could not be saved. Check available storage and choose a new destination.',
    'نسخهٔ پشتیبان رمزگذاری‌شده ذخیره نشد. فضای آزاد را بررسی کنید و مقصد جدیدی انتخاب کنید.',
  ),

  /// Partial output could remain.
  partial(
    'The destination may contain an incomplete file. Create a new verified backup before relying on it.',
    'ممکن است فایل ناقصی در مقصد باقی مانده باشد. پیش از اتکا به آن، نسخهٔ پشتیبان جدید و تأییدشده‌ای ایجاد کنید.',
  ),

  /// No reliable readback acknowledgement.
  unverified(
    'The output could not be verified and may remain at the chosen location. Create a new verified backup.',
    'خروجی قابل تأیید نبود و ممکن است در محل انتخاب‌شده باقی مانده باشد. نسخهٔ پشتیبان جدید و تأییدشده‌ای ایجاد کنید.',
  ),

  /// Stale destination scope.
  destinationChanged(
    'This installation changed after review. Review it again before confirming replacement.',
    'این نصب پس از بررسی تغییر کرده است. پیش از تأیید جایگزینی، آن را دوباره بررسی کنید.',
  ),

  /// Another operation has exclusive admission.
  busy(
    'Local storage is busy. Wait for the current operation to end and try again.',
    'فضای ذخیره‌سازی محلی مشغول است. پس از پایان عملیات جاری دوباره تلاش کنید.',
  ),

  /// Native cleanup failed before data replacement.
  cleanupBlocked(
    'Replacement stopped because outgoing reminder cleanup could not be confirmed. Review the installation before trying again.',
    'جایگزینی متوقف شد زیرا پاک‌سازی یادآورهای قبلی قابل تأیید نبود. پیش از تلاش دوباره، نصب را بررسی کنید.',
  ),

  /// Verified original data after rollback.
  rolledBack(
    'Restoration did not complete. The original local data was verified.',
    'بازیابی کامل نشد. داده‌های محلی اصلی بررسی و تأیید شدند.',
  ),

  /// Commit/reload acknowledgement is uncertain.
  unknown(
    'The replacement result is unknown. Verify local storage before opening the workspace. Verification never repeats replacement.',
    'نتیجهٔ جایگزینی مشخص نیست. پیش از باز کردن محیط کار، فضای ذخیره‌سازی محلی را بررسی کنید. بررسی، جایگزینی را تکرار نمی‌کند.',
  ),

  /// Verified restore and completed reminder pass.
  restored(
    'Local data restored and verified. Reminder reconciliation completed.',
    'داده‌های محلی بازیابی و تأیید شدند. هماهنگ‌سازی یادآورها تکمیل شد.',
  ),

  /// Verified data restore, separate reminder status.
  restoredPending(
    'Local data restored and verified.',
    'داده‌های محلی بازیابی و تأیید شدند.',
  );

  /// Stores the complete English and Persian translations.
  const RecoveryText(this.english, this.persian);

  /// English fallback within the application's supported locale set.
  final String english;

  /// Persian copy, shaped and ordered by Material's RTL locale.
  final String persian;

  /// Resolves the text using the same locale as Material controls.
  String inContext(BuildContext context) =>
      Localizations.localeOf(context).languageCode == 'fa' ? persian : english;

  /// Safe, exhaustive mapping for engine and scoped file outcomes.
  static RecoveryText forStatus(RecoveryStatus status) => switch (status) {
    RecoveryStatus.ready => ready,
    RecoveryStatus.exported => exported,
    RecoveryStatus.cancelled => cancelled,
    RecoveryStatus.noProfiles => noProfiles,
    RecoveryStatus.runningTimer => timerBlocked,
    RecoveryStatus.invalidBackup => invalid,
    RecoveryStatus.incompatibleBackup => incompatible,
    RecoveryStatus.authenticationFailed => authentication,
    RecoveryStatus.limitExceeded => limit,
    RecoveryStatus.fileReadFailed => readFailed,
    RecoveryStatus.fileWriteFailed => writeFailed,
    RecoveryStatus.exportPartial => partial,
    RecoveryStatus.exportUnverified => unverified,
    RecoveryStatus.destinationChanged => destinationChanged,
    RecoveryStatus.storageBusy => busy,
    RecoveryStatus.storageUnavailable => storageFailed,
    RecoveryStatus.reminderCleanupBlocked => cleanupBlocked,
    RecoveryStatus.rolledBack => rolledBack,
    RecoveryStatus.outcomeUnknown => unknown,
    RecoveryStatus.restored => restored,
    RecoveryStatus.restoredReminderPending => restoredPending,
    RecoveryStatus.unsupportedRuntime => unsupported,
  };

  /// The limited set of progress messages exposed by file and engine stages.
  static RecoveryText forProgress(RecoveryStep step) => switch (step) {
    RecoveryStep.encrypting => encrypting,
    RecoveryStep.publishing => publishing,
    RecoveryStep.reading => reading,
    RecoveryStep.validating => validating,
    RecoveryStep.reviewing => reviewing,
    RecoveryStep.restoring => restoring,
    RecoveryStep.resolving => resolving,
    RecoveryStep.reminders => reconciling,
    _ => ready,
  };

  /// Explanations for builds/runtimes that cannot offer file operations.
  static RecoveryText forAccess(RecoveryAccess access) => switch (access) {
    RecoveryAccess.evaluation => evaluation,
    RecoveryAccess.productionGated => gated,
    RecoveryAccess.unsupported => unsupported,
  };
}
