/* Demo window placement + DPI client-size + auto-exit helper for Windows 11 visual verification. */
#include <moonbit.h>
#include <stdint.h>
#include <stdio.h>

#ifdef _WIN32
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#include <windows.h>

void uin_winui3_place_and_record(
    uint64_t hwnd_u64, int32_t x, int32_t y, int32_t w, int32_t h, int32_t dark,
    const uint8_t *rect_path, int32_t rect_path_len) {
  HWND hwnd = (HWND)(uintptr_t)hwnd_u64;
  if (!hwnd) return;
  if (dark) {
    HMODULE dwm = LoadLibraryW(L"dwmapi.dll");
    if (dwm) {
      typedef HRESULT (WINAPI *pfn_dwm)(HWND, DWORD, LPCVOID, DWORD);
      pfn_dwm fn = (pfn_dwm)GetProcAddress(dwm, "DwmSetWindowAttribute");
      if (fn) {
        BOOL val = TRUE;
        fn(hwnd, 20 /* DWMWA_USE_IMMERSIVE_DARK_MODE */, &val, sizeof(val));
      }
    }
  }
  int32_t scr_w = GetSystemMetrics(SM_CXSCREEN);
  int32_t scr_h = GetSystemMetrics(SM_CYSCREEN);
  if (scr_w > 200 && w > scr_w - 24) w = scr_w - 24;
  if (scr_h > 200 && h > scr_h - 48) h = scr_h - 48;
  if (scr_w > 200 && x + w > scr_w) x = (scr_w - w) / 2;
  if (scr_h > 200 && y + h > scr_h) y = (scr_h - h) / 2;
  if (x < 0) x = 0;
  if (y < 0) y = 0;
  SetWindowPos(hwnd, HWND_TOPMOST, x, y, w, h, SWP_SHOWWINDOW);
  ShowWindow(hwnd, SW_SHOW);
  SetForegroundWindow(hwnd);
  UpdateWindow(hwnd);
  if (rect_path && rect_path_len > 0) {
    char path[512];
    int n = rect_path_len < 511 ? rect_path_len : 511;
    for (int i = 0; i < n; i++) path[i] = (char)rect_path[i];
    path[n] = 0;
    RECT r;
    if (GetWindowRect(hwnd, &r)) {
      FILE *f = fopen(path, "w");
      if (f) { fprintf(f, "%ld %ld %ld %ld\n", r.left, r.top, r.right, r.bottom); fclose(f); }
    }
  }
}

static double uin_winui3_dpi_scale(HWND hwnd) {
  HMODULE u32 = GetModuleHandleW(L"user32.dll");
  if (u32) {
    typedef UINT (WINAPI *pfn_dpi)(HWND);
    pfn_dpi fn = (pfn_dpi)GetProcAddress(u32, "GetDpiForWindow");
    if (fn) {
      UINT dpi = fn(hwnd);
      if (dpi > 0) return (double)dpi / 96.0;
    }
  }
  return 1.0;
}

double uin_winui3_client_width_dip(uint64_t hwnd_u64) {
  HWND hwnd = (HWND)(uintptr_t)hwnd_u64;
  RECT rc;
  if (!hwnd || !GetClientRect(hwnd, &rc)) return 0.0;
  return (double)(rc.right - rc.left) / uin_winui3_dpi_scale(hwnd);
}

double uin_winui3_client_height_dip(uint64_t hwnd_u64) {
  HWND hwnd = (HWND)(uintptr_t)hwnd_u64;
  RECT rc;
  if (!hwnd || !GetClientRect(hwnd, &rc)) return 0.0;
  return (double)(rc.bottom - rc.top) / uin_winui3_dpi_scale(hwnd);
}

static uint64_t g_quit_app = 0;
static VOID CALLBACK quit_cb(HWND h, UINT m, UINT_PTR id, DWORD t) {
  (void)h; (void)m; (void)id; (void)t;
  if (g_quit_app) {
    typedef HRESULT (STDMETHODCALLTYPE *pfn_exit)(void *);
    void *app = (void *)(uintptr_t)g_quit_app;
    ((pfn_exit)(*(void ***)app)[17])(app);
  }
  PostQuitMessage(0);
}

void uin_winui3_schedule_exit(uint64_t app_com_raw, int32_t ms) {
  g_quit_app = app_com_raw;
  SetTimer(NULL, 0, (UINT)(ms > 0 ? ms : 3500), quit_cb);
}
#else
void uin_winui3_place_and_record(
    uint64_t hwnd_u64, int32_t x, int32_t y, int32_t w, int32_t h, int32_t dark,
    const uint8_t *rect_path, int32_t rect_path_len) {
  (void)hwnd_u64; (void)x; (void)y; (void)w; (void)h; (void)dark; (void)rect_path; (void)rect_path_len;
}
double uin_winui3_client_width_dip(uint64_t hwnd_u64) { (void)hwnd_u64; return 0.0; }
double uin_winui3_client_height_dip(uint64_t hwnd_u64) { (void)hwnd_u64; return 0.0; }
void uin_winui3_schedule_exit(uint64_t app_com_raw, int32_t ms) {
  (void)app_com_raw; (void)ms;
}
#endif
