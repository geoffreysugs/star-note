#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>

#include <algorithm>

#include "flutter_window.h"
#include "utils.h"

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
  // Attach to console when present (e.g., 'flutter run') or create a
  // new console when running with a debugger.
  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  // Initialize COM, so that it is available for use in the library and/or
  // plugins.
  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

  flutter::DartProject project(L"data");

  std::vector<std::string> command_line_arguments =
      GetCommandLineArguments();

  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project);
  // Open at a comfortable planning size, centred, and never larger than the
  // work area (taskbar excluded). Sizes are logical; Win32Window scales them
  // by the monitor DPI.
  RECT work{};
  ::SystemParametersInfo(SPI_GETWORKAREA, 0, &work, 0);
  const double scale =
      ::GetDpiForSystem() / static_cast<double>(USER_DEFAULT_SCREEN_DPI);
  const int work_w = static_cast<int>((work.right - work.left) / scale);
  const int work_h = static_cast<int>((work.bottom - work.top) / scale);
  const int width = (std::min)(1280, work_w - 48);
  const int height = (std::min)(820, work_h - 48);
  Win32Window::Point origin(
      static_cast<int>(work.left / scale) + (work_w - width) / 2,
      static_cast<int>(work.top / scale) + (work_h - height) / 2);
  Win32Window::Size size(width, height);

  // Window title follows the Windows display language. The Dart side owns
  // all other strings; this is the only native one, shown before Flutter
  // starts. "\u89C0\u661F\u624B\u5E16" is the Chinese product name.
  const bool is_chinese =
      PRIMARYLANGID(::GetUserDefaultUILanguage()) == LANG_CHINESE;
  const wchar_t* title = is_chinese ? L"\u89C0\u661F\u624B\u5E16" : L"Star Note";
  if (!window.Create(title, origin, size)) {
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  ::CoUninitialize();
  return EXIT_SUCCESS;
}
