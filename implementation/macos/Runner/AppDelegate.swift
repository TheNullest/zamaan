// macOS application lifecycle adapter. Delegates engine behavior to Flutter and controls
// window-close termination/restoration policy only.
//
import Cocoa
import FlutterMacOS

/// Native lifecycle owner delegating application behavior to Flutter.
@main
class AppDelegate: FlutterAppDelegate {
  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    return true
  }

  override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
    return true
  }
}
