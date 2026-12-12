// Declares the Flutter host window and its engine-controller ownership. The controller
// lifetime is bounded by the native window.
//
#ifndef RUNNER_FLUTTER_WINDOW_H_
#define RUNNER_FLUTTER_WINDOW_H_

#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>

#include <memory>

#include "win32_window.h"

// A window that does nothing but host a Flutter view.
class FlutterWindow : public Win32Window {
 public:
  // Creates a new FlutterWindow hosting a Flutter view running |project|.
  explicit FlutterWindow(const flutter::DartProject& project);
  virtual ~FlutterWindow();

 protected:
  // Win32Window:
  bool OnCreate() override;
  void OnDestroy() override;
  LRESULT MessageHandler(HWND window, UINT const message, WPARAM const wparam,
                         LPARAM const lparam) noexcept override;

 private:
  // The project to run.
  flutter::DartProject project_;

  // The Flutter instance hosted by this window.
  std::unique_ptr<flutter::FlutterViewController> flutter_controller_;

  // Owns the handler while the engine is alive; unregistered before teardown.
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>>
      device_timezone_channel_;

  // Owns the recovery picker handler on the same COM apartment as the window.
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>>
      recovery_picker_channel_;
};

#endif  // RUNNER_FLUTTER_WINDOW_H_
