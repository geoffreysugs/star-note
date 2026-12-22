#include "flutter_window.h"

#include <commdlg.h>
#include <knownfolders.h>
#include <shellapi.h>
#include <shlobj.h>

#include <algorithm>
#include <cctype>
#include <cwchar>
#include <optional>
#include <string>

#include "flutter/generated_plugin_registrant.h"
#include "resource.h"

namespace {

constexpr UINT kTrayIconCallbackMessage = WM_APP + 101;
constexpr UINT kTrayIconId = 1;

void CopyUtf16Truncated(wchar_t* dest, size_t dest_count,
                        const std::wstring& src) {
  if (dest == nullptr || dest_count == 0) {
    return;
  }
  const size_t max_units = dest_count - 1;
  size_t len = (std::min)(src.size(), max_units);
  // Avoid splitting a UTF-16 surrogate pair at the truncation boundary.
  if (len > 0 && len < src.size() && IS_HIGH_SURROGATE(src[len - 1])) {
    --len;
  }
  if (len > 0) {
    wmemcpy(dest, src.data(), len);
  }
  dest[len] = L'\0';
}

bool IsSafeHttpsUrl(const std::string& url) {
  if (url.size() < 9 || url.size() > 2048) {
    return false;
  }
  std::string prefix = url.substr(0, 8);
  std::transform(prefix.begin(), prefix.end(), prefix.begin(),
                 [](unsigned char c) { return static_cast<char>(std::tolower(c)); });
  if (prefix != "https://") {
    return false;
  }
  for (unsigned char c : url) {
    if (c <= 0x20 || c == 0x7F) {
      return false;
    }
  }
  return true;
}

std::wstring Utf8ToWide(const std::string& input) {
  if (input.empty()) {
    return std::wstring();
  }
  int len = MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, input.data(),
                                static_cast<int>(input.size()), nullptr, 0);
  if (len <= 0) {
    return std::wstring();
  }
  std::wstring out(static_cast<size_t>(len), L'\0');
  MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, input.data(),
                      static_cast<int>(input.size()), out.data(), len);
  return out;
}

std::string WideToUtf8(const wchar_t* input) {
  if (input == nullptr || *input == L'\0') {
    return std::string();
  }
  int len = WideCharToMultiByte(CP_UTF8, WC_ERR_INVALID_CHARS, input, -1,
                                nullptr, 0, nullptr, nullptr);
  if (len <= 1) {
    return std::string();
  }
  std::string out(static_cast<size_t>(len - 1), '\0');
  WideCharToMultiByte(CP_UTF8, WC_ERR_INVALID_CHARS, input, -1, out.data(),
                      len - 1, nullptr, nullptr);
  return out;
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
  RegisterPlugins(flutter_controller_->engine());

  window_channel_ =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          flutter_controller_->engine()->messenger(), "io.starnote/window",
          &flutter::StandardMethodCodec::GetInstance());
  window_channel_->SetMethodCallHandler(
      [this](const flutter::MethodCall<flutter::EncodableValue>& call,
             std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>
                 result) {
        if (call.method_name() == "setDarkTitleBar") {
          bool dark = true;
          const auto* args = call.arguments();
          if (const auto* flag = std::get_if<bool>(args)) {
            dark = *flag;
          } else if (const auto* map =
                         std::get_if<flutter::EncodableMap>(args)) {
            auto it = map->find(flutter::EncodableValue("dark"));
            if (it != map->end()) {
              if (const auto* val = std::get_if<bool>(&it->second)) {
                dark = *val;
              } else {
                result->Error("INVALID_ARGS",
                              "'dark' argument must be a boolean");
                return;
              }
            } else {
              result->Error("INVALID_ARGS",
                            "Missing 'dark' boolean argument");
              return;
            }
          } else {
            result->Error("INVALID_ARGS",
                          "Expected boolean or {'dark': bool}");
            return;
          }
          this->SetDarkTitleBar(dark);
          result->Success();
          return;
        }
        result->NotImplemented();
      });

  links_channel_ =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          flutter_controller_->engine()->messenger(), "io.starnote/links",
          &flutter::StandardMethodCodec::GetInstance());
  links_channel_->SetMethodCallHandler(
      [this](const flutter::MethodCall<flutter::EncodableValue>& call,
             std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>
                 result) {
        if (call.method_name() == "openExternalUrl") {
          std::string url;
          const auto* args = call.arguments();
          if (const auto* map = std::get_if<flutter::EncodableMap>(args)) {
            auto it = map->find(flutter::EncodableValue("url"));
            if (it != map->end()) {
              if (const auto* val = std::get_if<std::string>(&it->second)) {
                url = *val;
              }
            }
          }
          if (!IsSafeHttpsUrl(url)) {
            result->Success(flutter::EncodableValue(false));
            return;
          }
          std::wstring wide_url = Utf8ToWide(url);
          if (wide_url.empty()) {
            result->Success(flutter::EncodableValue(false));
            return;
          }
          HINSTANCE opened = ShellExecuteW(
              GetHandle(), L"open", wide_url.c_str(), nullptr, nullptr,
              SW_SHOWNORMAL);
          bool ok = reinterpret_cast<INT_PTR>(opened) > 32;
          result->Success(flutter::EncodableValue(ok));
          return;
        }
        result->NotImplemented();
      });

  export_channel_ =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          flutter_controller_->engine()->messenger(), "io.starnote/export",
          &flutter::StandardMethodCodec::GetInstance());
  export_channel_->SetMethodCallHandler(
      [](const flutter::MethodCall<flutter::EncodableValue>& call,
         std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>
             result) {
        if (call.method_name() == "getDocumentsDirectory") {
          PWSTR wide_path = nullptr;
          HRESULT hr = SHGetKnownFolderPath(
              FOLDERID_Documents, KF_FLAG_DEFAULT, nullptr, &wide_path);
          std::string utf8_path;
          if (SUCCEEDED(hr) && wide_path != nullptr) {
            utf8_path = WideToUtf8(wide_path);
          }
          if (wide_path != nullptr) {
            CoTaskMemFree(wide_path);
          }
          if (!utf8_path.empty()) {
            result->Success(flutter::EncodableValue(utf8_path));
          } else {
            result->Success();
          }
          return;
        }
        result->NotImplemented();
      });

  // Journal photo picker and shared list file picker: plain read-only
  // open-file dialogs. Chosen files are never modified by the runner.
  media_channel_ =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          flutter_controller_->engine()->messenger(), "io.starnote/media",
          &flutter::StandardMethodCodec::GetInstance());
  media_channel_->SetMethodCallHandler(
      [this](const flutter::MethodCall<flutter::EncodableValue>& call,
             std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>
                 result) {
        const bool is_image = call.method_name() == "pickImage";
        const bool is_shared_list = call.method_name() == "pickSharedList";
        if (!is_image && !is_shared_list) {
          result->NotImplemented();
          return;
        }
        std::wstring title = L"Star Note";
        std::wstring filter_label =
            is_image ? L"Images" : L"Star Note lists";
        std::wstring all_files_label = L"All files";
        if (const auto* map =
                std::get_if<flutter::EncodableMap>(call.arguments())) {
          auto read_wide = [&](const char* key, std::wstring& dest) {
            auto it = map->find(flutter::EncodableValue(key));
            if (it != map->end()) {
              if (const auto* val = std::get_if<std::string>(&it->second)) {
                std::wstring wide = Utf8ToWide(*val);
                if (!wide.empty()) {
                  dest = std::move(wide);
                }
              }
            }
          };
          read_wide("title", title);
          read_wide("filterLabel", filter_label);
          read_wide("allFilesLabel", all_files_label);
        }
        // Build double-null-terminated lpstrFilter owned by this scope until
        // GetOpenFileNameW returns.
        std::wstring filter;
        if (is_image) {
          filter.append(filter_label);
          filter.append(L" (*.jpg;*.jpeg;*.png;*.webp;*.gif;*.bmp)");
          filter.push_back(L'\0');
          filter.append(L"*.jpg;*.jpeg;*.png;*.webp;*.gif;*.bmp");
          filter.push_back(L'\0');
          filter.push_back(L'\0');
        } else {
          filter.append(filter_label);
          filter.append(L" (*.json;*.csv)");
          filter.push_back(L'\0');
          filter.append(L"*.json;*.csv");
          filter.push_back(L'\0');
          filter.append(all_files_label);
          filter.append(L" (*.*)");
          filter.push_back(L'\0');
          filter.append(L"*.*");
          filter.push_back(L'\0');
          filter.push_back(L'\0');
        }
        // 32K wide chars covers long (\\?\) paths.
        std::wstring buffer(32768, L'\0');
        OPENFILENAMEW ofn = {};
        ofn.lStructSize = sizeof(ofn);
        ofn.hwndOwner = GetHandle();
        ofn.lpstrFilter = filter.c_str();
        ofn.nFilterIndex = 1;
        ofn.lpstrFile = buffer.data();
        ofn.nMaxFile = static_cast<DWORD>(buffer.size());
        ofn.lpstrTitle = title.c_str();
        ofn.Flags = OFN_FILEMUSTEXIST | OFN_PATHMUSTEXIST | OFN_HIDEREADONLY |
                    OFN_NOCHANGEDIR | OFN_EXPLORER;
        if (!GetOpenFileNameW(&ofn)) {
          DWORD err = CommDlgExtendedError();
          if (err == 0) {
            // User cancelled.
            result->Success();
          } else {
            result->Error("unavailable", "Open file dialog failed");
          }
          return;
        }
        std::string path = WideToUtf8(buffer.c_str());
        if (path.empty()) {
          result->Error("unavailable", "Selected path is not valid UTF-16");
          return;
        }
        flutter::EncodableMap picked;
        picked[flutter::EncodableValue("path")] = flutter::EncodableValue(path);
        if (is_image) {
          picked[flutter::EncodableValue("temporary")] =
              flutter::EncodableValue(false);
        }
        result->Success(flutter::EncodableValue(picked));
      });

  notifications_channel_ =
      std::make_unique<flutter::MethodChannel<flutter::EncodableValue>>(
          flutter_controller_->engine()->messenger(),
          "io.starnote/notifications",
          &flutter::StandardMethodCodec::GetInstance());
  notifications_channel_->SetMethodCallHandler(
      [this](const flutter::MethodCall<flutter::EncodableValue>& call,
             std::unique_ptr<flutter::MethodResult<flutter::EncodableValue>>
                 result) {
        if (call.method_name() == "checkPermission" ||
            call.method_name() == "requestPermission") {
          // Win32 tray balloon notifications do not require a runtime prompt.
          result->Success(flutter::EncodableValue("granted"));
          return;
        }
        if (call.method_name() == "show") {
          const auto* map =
              std::get_if<flutter::EncodableMap>(call.arguments());
          if (map == nullptr) {
            result->Error("INVALID_ARGS", "Expected notification payload map");
            return;
          }
          auto read_string = [&](const char* key, std::string& out) -> bool {
            auto it = map->find(flutter::EncodableValue(key));
            if (it == map->end()) {
              return false;
            }
            const auto* val = std::get_if<std::string>(&it->second);
            if (val == nullptr) {
              return false;
            }
            out = *val;
            return true;
          };
          std::string id;
          std::string title;
          std::string body;
          if (!read_string("id", id) || id.empty() ||
              !read_string("title", title) || !read_string("body", body)) {
            result->Error("INVALID_ARGS",
                          "Notification payload requires id, title, and body");
            return;
          }
          bool is_solar_safety = false;
          auto solar_it = map->find(flutter::EncodableValue("isSolarSafety"));
          if (solar_it != map->end()) {
            if (const auto* flag = std::get_if<bool>(&solar_it->second)) {
              is_solar_safety = *flag;
            }
          }
          const bool ok =
              this->ShowBalloonNotification(id, title, body, is_solar_safety);
          result->Success(flutter::EncodableValue(ok));
          return;
        }
        if (call.method_name() == "cancel") {
          std::string id;
          if (const auto* map =
                  std::get_if<flutter::EncodableMap>(call.arguments())) {
            auto it = map->find(flutter::EncodableValue("id"));
            if (it != map->end()) {
              if (const auto* val = std::get_if<std::string>(&it->second)) {
                id = *val;
              }
            }
          }
          if (!id.empty()) {
            this->ClearBalloonNotification(true, id);
          }
          result->Success();
          return;
        }
        if (call.method_name() == "cancelAll") {
          this->ClearBalloonNotification(false, "");
          result->Success();
          return;
        }
        result->NotImplemented();
      });

  SetChildContent(flutter_controller_->view()->GetNativeWindow());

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
  if (notifications_channel_) {
    notifications_channel_->SetMethodCallHandler(nullptr);
    notifications_channel_ = nullptr;
  }
  RemoveNotifyIcon();
  if (media_channel_) {
    media_channel_->SetMethodCallHandler(nullptr);
    media_channel_ = nullptr;
  }
  if (export_channel_) {
    export_channel_->SetMethodCallHandler(nullptr);
    export_channel_ = nullptr;
  }
  if (links_channel_) {
    links_channel_->SetMethodCallHandler(nullptr);
    links_channel_ = nullptr;
  }
  if (window_channel_) {
    window_channel_->SetMethodCallHandler(nullptr);
    window_channel_ = nullptr;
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
  // Explorer broadcasts this after it restarts, when every tray icon is gone.
  // It can also be sent while the icon still exists (e.g. a DPI change), so
  // remove any leftover first; otherwise NIM_ADD would fail as a duplicate.
  static const UINT taskbar_created_message =
      RegisterWindowMessageW(L"TaskbarCreated");
  if (taskbar_created_message != 0 && message == taskbar_created_message &&
      notify_icon_added_) {
    RemoveNotifyIcon();
    EnsureNotifyIconAdded();
  }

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
    case kTrayIconCallbackMessage:
      // Clicking the balloon, clicking the icon, or choosing it by keyboard.
      if (LOWORD(lparam) == NIN_BALLOONUSERCLICK ||
          LOWORD(lparam) == NIN_SELECT || LOWORD(lparam) == NIN_KEYSELECT) {
        if (IsIconic(hwnd)) {
          ShowWindow(hwnd, SW_RESTORE);
        } else {
          ShowWindow(hwnd, SW_SHOW);
        }
        SetForegroundWindow(hwnd);
        return 0;
      }
      break;
    case WM_FONTCHANGE:
      flutter_controller_->engine()->ReloadSystemFonts();
      break;
  }

  return Win32Window::MessageHandler(hwnd, message, wparam, lparam);
}

bool FlutterWindow::EnsureNotifyIconAdded() {
  if (notify_icon_added_) {
    return true;
  }
  NOTIFYICONDATAW nid = {};
  nid.cbSize = sizeof(NOTIFYICONDATAW);
  nid.hWnd = GetHandle();
  nid.uID = kTrayIconId;
  nid.uFlags = NIF_MESSAGE | NIF_ICON | NIF_TIP;
  nid.uCallbackMessage = kTrayIconCallbackMessage;
  nid.hIcon =
      LoadIcon(GetModuleHandle(nullptr), MAKEINTRESOURCE(IDI_APP_ICON));
  CopyUtf16Truncated(nid.szTip, ARRAYSIZE(nid.szTip), L"Star Note");
  if (!Shell_NotifyIconW(NIM_ADD, &nid)) {
    return false;
  }
  nid.uVersion = NOTIFYICON_VERSION_4;
  Shell_NotifyIconW(NIM_SETVERSION, &nid);
  notify_icon_added_ = true;
  notify_icon_hwnd_ = nid.hWnd;
  return true;
}

void FlutterWindow::RemoveNotifyIcon() {
  if (!notify_icon_added_) {
    return;
  }
  NOTIFYICONDATAW nid = {};
  nid.cbSize = sizeof(NOTIFYICONDATAW);
  nid.hWnd = notify_icon_hwnd_;
  nid.uID = kTrayIconId;
  Shell_NotifyIconW(NIM_DELETE, &nid);
  notify_icon_added_ = false;
  notify_icon_hwnd_ = nullptr;
  active_notification_id_.clear();
}

bool FlutterWindow::ShowBalloonNotification(const std::string& id,
                                            const std::string& title,
                                            const std::string& body,
                                            bool is_solar_safety) {
  if (!EnsureNotifyIconAdded()) {
    return false;
  }
  const std::wstring wide_title = Utf8ToWide(title);
  const std::wstring wide_body = Utf8ToWide(body);
  NOTIFYICONDATAW nid = {};
  nid.cbSize = sizeof(NOTIFYICONDATAW);
  nid.hWnd = notify_icon_hwnd_;
  nid.uID = kTrayIconId;
  nid.uFlags = NIF_INFO;
  CopyUtf16Truncated(nid.szInfoTitle, ARRAYSIZE(nid.szInfoTitle),
                     wide_title.empty() ? L"Star Note" : wide_title);
  CopyUtf16Truncated(nid.szInfo, ARRAYSIZE(nid.szInfo), wide_body);
  nid.dwInfoFlags =
      is_solar_safety ? NIIF_WARNING : (NIIF_INFO | NIIF_RESPECT_QUIET_TIME);
  if (!Shell_NotifyIconW(NIM_MODIFY, &nid)) {
    // The shell may have lost the icon; register it again and retry once so a
    // solar safety reminder is not dropped silently.
    RemoveNotifyIcon();
    if (!EnsureNotifyIconAdded()) {
      return false;
    }
    nid.hWnd = notify_icon_hwnd_;
    if (!Shell_NotifyIconW(NIM_MODIFY, &nid)) {
      return false;
    }
  }
  active_notification_id_ = id;
  return true;
}

void FlutterWindow::ClearBalloonNotification(bool only_if_active_matches,
                                             const std::string& id) {
  if (!notify_icon_added_) {
    return;
  }
  if (only_if_active_matches && active_notification_id_ != id) {
    return;
  }
  NOTIFYICONDATAW nid = {};
  nid.cbSize = sizeof(NOTIFYICONDATAW);
  nid.hWnd = notify_icon_hwnd_;
  nid.uID = kTrayIconId;
  nid.uFlags = NIF_INFO;
  nid.szInfoTitle[0] = L'\0';
  nid.szInfo[0] = L'\0';
  Shell_NotifyIconW(NIM_MODIFY, &nid);
  active_notification_id_.clear();
}
