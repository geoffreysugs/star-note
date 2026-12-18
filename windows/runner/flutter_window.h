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

  // Platform channel for window chrome (title-bar dark/light mode).
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>>
      window_channel_;

  // Platform channel for opening validated external HTTPS links.
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>>
      links_channel_;

  // Platform channel for export helpers (e.g. Known Folder Documents path).
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>>
      export_channel_;

  // Platform channel for the journal photo picker (native open-file dialog).
  std::unique_ptr<flutter::MethodChannel<flutter::EncodableValue>>
      media_channel_;
};

#endif  // RUNNER_FLUTTER_WINDOW_H_
