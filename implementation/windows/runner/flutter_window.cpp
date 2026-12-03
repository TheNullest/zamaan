// Owns the Flutter view controller inside a Win32 host. Registers plugins, waits for the
// first frame, forwards native messages, and exposes named timezone discovery.
//
#include "flutter_window.h"

#include <optional>
#include <string>

#include <icu.h>

#include "flutter/generated_plugin_registrant.h"

// Use the system ICU CLDR mapping, not registry display names, offsets or a
// second timezone database. This link is available on supported Windows 10/11.
#pragma comment(lib, "icu.lib")

namespace {

// Reads the active Windows key on every call and maps it to CLDR's territory
// 001 IANA representative. Unrecognized or custom Windows keys fail closed.
std::optional<std::string> CaptureDeviceTimezone() {
  DYNAMIC_TIME_ZONE_INFORMATION info{};
  if (GetDynamicTimeZoneInformation(&info) == TIME_ZONE_ID_INVALID ||
      info.TimeZoneKeyName[0] == L'\0' || info.DynamicDaylightTimeDisabled) {
    // A custom no-DST mode must not be projected with the zone's ordinary rules.
    return std::nullopt;
  }
  const std::u16string windows_id(
      info.TimeZoneKeyName,
      info.TimeZoneKeyName + std::char_traits<wchar_t>::length(info.TimeZoneKeyName));
  UChar iana[128]{};
  UErrorCode status = U_ZERO_ERROR;
  const int32_t size = ucal_getTimeZoneIDForWindowsID(
      windows_id.data(), static_cast<int32_t>(windows_id.size()), "001", iana,
      static_cast<int32_t>(sizeof(iana) / sizeof(iana[0])), &status);
  // An empty result means no mapping. Also reject an unterminated/truncated
  // answer rather than returning a partial zone identifier to Dart.
  if (U_FAILURE(status) || size <= 0 ||
      size >= static_cast<int32_t>(sizeof(iana) / sizeof(iana[0]))) {
    return std::nullopt;
  }
  // IANA names are ASCII. Reject unexpected data rather than narrowing it.
  std::string name;
  for (int32_t index = 0; index < size; ++index) {
    if (iana[index] > 127) return std::nullopt;
    name.push_back(static_cast<char>(iana[index]));
  }
  return name;
}

}  // namespace

FlutterWindow::FlutterWindow(const flutter::DartProject& project)
    : project_(project) {}

FlutterWindow::~FlutterWindow() {}

bool FlutterWindow::OnCreate() {
  if (!Win32Window::OnCreate()) {
    return false;
  }

  RECT frame = GetClientArea();

  // The size here must match the window dimensions to avoid unnecessary surface
  // creation / destruction in the startup path.
  flutter_controller_ = std::make_unique<flutter::FlutterViewController>(
      frame.right - frame.left, frame.bottom - frame.top, project_);
  // Ensure that basic setup of the controller was successful.
  if (!flutter_controller_->engine() || !flutter_controller_->view()) {
    return false;
  }
  // Bind generated platform plugins to this engine, not a second application graph.
  RegisterPlugins(flutter_controller_->engine());
  device_timezone_channel_ =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          flutter_controller_->engine()->messenger(), "zamaan/device_timezone",
          &flutter::StandardMethodCodec::GetInstance());
  // The host answers synchronously on the engine thread and owns no zone cache.
  device_timezone_channel_->SetMethodCallHandler(
      [](const auto& call, auto result) {
        if (call.method_name() != "capture") {
          result->NotImplemented();
          return;
        }
        if (const auto name = CaptureDeviceTimezone()) {
          result->Success(flutter::EncodableValue(*name));
        } else {
          result->Error("unsupported_device_timezone",
                        "Windows did not provide a supported named timezone.");
        }
      });
  SetChildContent(flutter_controller_->view()->GetNativeWindow());

  // Delay visible content until Flutter has a frame; engine ownership stays here.
  flutter_controller_->engine()->SetNextFrameCallback([&]() {
    this->Show();
  });

  // Flutter can complete the first frame before the "show window" callback is
  // registered. The following call ensures a frame is pending to ensure the
  // window is shown. It is a no-op if the first frame hasn't completed yet.
  flutter_controller_->ForceRedraw();

  return true;
}

void FlutterWindow::OnDestroy() {
  // Remove the handler while the engine's messenger is still available.
  if (device_timezone_channel_) {
    device_timezone_channel_->SetMethodCallHandler(nullptr);
    device_timezone_channel_.reset();
  }
  if (flutter_controller_) {
    flutter_controller_ = nullptr;
  }

  Win32Window::OnDestroy();
}

LRESULT
FlutterWindow::MessageHandler(HWND hwnd, UINT const message,
                              WPARAM const wparam,
                              LPARAM const lparam) noexcept {
  // Give Flutter, including plugins, an opportunity to handle window messages.
  if (flutter_controller_) {
    std::optional<LRESULT> result =
        flutter_controller_->HandleTopLevelWindowProc(hwnd, message, wparam,
                                                      lparam);
    if (result) {
      return *result;
    }
  }

  switch (message) {
    case WM_FONTCHANGE:
      flutter_controller_->engine()->ReloadSystemFonts();
      break;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}
