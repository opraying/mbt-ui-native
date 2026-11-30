///|
/// Map an SF Symbol name (or freedesktop icon name) to a GTK4 / Freedesktop
/// icon theme name (`*-symbolic`). Already-freedesktop names are returned as-is.
pub fn sf_symbol_to_icon_name(symbol : String) -> String {
  match symbol {
    "" => ""
    // Navigation & actions
    "plus" | "plus.circle" | "plus.circle.fill" => "list-add-symbolic"
    "minus" | "minus.circle" | "minus.circle.fill" => "list-remove-symbolic"
    "xmark" | "xmark.circle" | "xmark.circle.fill" => "window-close-symbolic"
    "checkmark" | "checkmark.circle" | "checkmark.circle.fill" =>
      "object-select-symbolic"
    "chevron.left" | "arrow.left" => "go-previous-symbolic"
    "chevron.right" | "arrow.right" => "go-next-symbolic"
    "chevron.up" | "arrow.up" => "go-up-symbolic"
    "chevron.down" | "arrow.down" => "go-down-symbolic"
    "arrow.clockwise" | "arrow.triangle.2.circlepath" => "view-refresh-symbolic"
    "magnifyingglass" => "system-search-symbolic"
    "line.3.horizontal" | "sidebar.left" => "open-menu-symbolic"
    "ellipsis" | "ellipsis.circle" => "view-more-symbolic"
    "slider.horizontal.3" => "preferences-other-symbolic"
    "gear" | "gearshape" | "gearshape.fill" => "emblem-system-symbolic"
    // Documents, folders & editing
    "doc" | "doc.text" | "doc.text.fill" => "text-x-generic-symbolic"
    "doc.on.doc" | "doc.on.clipboard" => "edit-copy-symbolic"
    "folder" | "folder.fill" => "folder-symbolic"
    "trash" | "trash.fill" => "user-trash-symbolic"
    "pencil" | "square.and.pencil" => "document-edit-symbolic"
    "square.and.arrow.down" | "tray.and.arrow.down" => "document-save-symbolic"
    "square.and.arrow.up" => "document-send-symbolic"
    "paperclip" => "mail-attachment-symbolic"
    "link" => "insert-link-symbolic"
    "pin" | "pin.fill" => "view-pin-symbolic"
    "bookmark" | "bookmark.fill" => "user-bookmarks-symbolic"
    "star" | "star.fill" => "starred-symbolic"
    "heart" | "heart.fill" => "emblem-favorite-symbolic"
    "tag" | "tag.fill" => "mail-label-symbolic"
    "tray" | "tray.fill" | "tray.full" => "mail-inbox-symbolic"
    // Communication & status
    "bell" | "bell.fill" => "preferences-system-notifications-symbolic"
    "envelope" | "envelope.fill" => "mail-unread-symbolic"
    "bubble.left" | "message" | "message.fill" => "user-available-symbolic"
    "person" | "person.fill" | "person.circle" => "avatar-default-symbolic"
    "person.2" | "person.2.fill" => "system-users-symbolic"
    "info.circle" | "info.circle.fill" => "dialog-information-symbolic"
    "exclamationmark.triangle" | "exclamationmark.triangle.fill" =>
      "dialog-warning-symbolic"
    "exclamationmark.circle" | "exclamationmark.octagon" =>
      "dialog-error-symbolic"
    "questionmark.circle" => "dialog-question-symbolic"
    "lock" | "lock.fill" => "changes-prevent-symbolic"
    "lock.open" | "lock.open.fill" => "changes-allow-symbolic"
    "eye" | "eye.fill" => "view-reveal-symbolic"
    "eye.slash" | "eye.slash.fill" => "view-conceal-symbolic"
    // Media & controls
    "play" | "play.fill" => "media-playback-start-symbolic"
    "pause" | "pause.fill" => "media-playback-pause-symbolic"
    "stop" | "stop.fill" => "media-playback-stop-symbolic"
    "speaker.wave.2" | "speaker.wave.3" => "audio-volume-high-symbolic"
    "speaker.slash" => "audio-volume-muted-symbolic"
    "sun.max" | "sun.max.fill" => "weather-clear-symbolic"
    "moon" | "moon.fill" => "weather-clear-night-symbolic"
    "sparkles" | "wand.and.stars" => "emblem-default-symbolic"
    "bolt" | "bolt.fill" => "battery-full-charging-symbolic"
    "clock" | "clock.fill" => "preferences-system-time-symbolic"
    "calendar" => "x-office-calendar-symbolic"
    "globe" => "network-workgroup-symbolic"
    "wifi" => "network-wireless-symbolic"
    "house" | "house.fill" => "go-home-symbolic"
    "terminal" | "chevron.left.forwardslash.chevron.right" =>
      "utilities-terminal-symbolic"
    "cpu" | "memorychip" => "computer-symbolic"
    "chart.bar" | "chart.bar.fill" => "utilities-system-monitor-symbolic"
    "list.bullet" | "checklist" => "view-list-symbolic"
    "square.grid.2x2" => "view-grid-symbolic"
    other => other
  }
}

///|
/// Default GTK4 semantic stylesheet mapping `UiNative` surface, typography,
/// color, and chrome tokens onto GTK CSS classes.
const GTK_THEME_CSS : String =
  #|/* opraying/ui-native GTK4 semantic styles */
  #|.uin-surface-window { background-color: @window_bg_color; }
  #|.uin-surface-sidebar { background-color: alpha(@window_fg_color, 0.04); }
  #|.uin-surface-toolbar { background-color: alpha(@window_fg_color, 0.03); border-bottom: 1px solid alpha(@borders, 0.7); }
  #|.uin-surface-card { background-color: @view_bg_color; border-radius: 10px; box-shadow: 0 1px 2px alpha(black, 0.06); }
  #|.uin-surface-subtle-card { background-color: alpha(@window_fg_color, 0.045); border-radius: 8px; }
  #|.uin-surface-selected-row { background-color: alpha(@accent_bg_color, 0.16); border-radius: 7px; }
  #|.uin-surface-banner { background-color: alpha(@accent_bg_color, 0.12); border-radius: 8px; }
  #|.uin-surface-popover { background-color: @popover_bg_color; border-radius: 10px; }
  #|.uin-border { border: 1px solid alpha(@borders, 0.85); }
  #|.uin-radius-sm { border-radius: 6px; }
  #|.uin-radius-md { border-radius: 10px; }
  #|.uin-radius-lg { border-radius: 14px; }
  #|.uin-radius-pill { border-radius: 999px; }
  #|.uin-role-hero-title { font-size: 24px; font-weight: 700; }
  #|.uin-role-title { font-size: 18px; font-weight: 600; }
  #|.uin-role-section-header { font-size: 12px; font-weight: 600; opacity: 0.72; }
  #|.uin-role-body { font-size: 13px; font-weight: 400; }
  #|.uin-role-caption { font-size: 11px; font-weight: 400; opacity: 0.72; }
  #|.uin-role-mono { font-family: monospace; font-size: 12px; }
  #|.uin-weight-regular { font-weight: 400; }
  #|.uin-weight-medium { font-weight: 500; }
  #|.uin-weight-semibold { font-weight: 600; }
  #|.uin-weight-bold { font-weight: 700; }
  #|.uin-color-primary { color: @window_fg_color; }
  #|.uin-color-secondary { opacity: 0.72; }
  #|.uin-color-tertiary { opacity: 0.50; }
  #|.uin-color-accent { color: @accent_color; }
  #|.uin-color-blue { color: #3584e4; }
  #|.uin-color-green { color: #26a269; }
  #|.uin-color-orange { color: #e66100; }
  #|.uin-color-teal { color: #2190a4; }
  #|.uin-color-purple { color: #813d9c; }
  #|.uin-color-pink { color: #c01c78; }
  #|.uin-color-danger { color: #e01b24; }
  #|.uin-row-button { padding: 0; min-width: 0; min-height: 0; border-radius: 7px; }
  #|.uin-row-button:hover { background-color: alpha(@window_fg_color, 0.06); }
  #|.uin-row-button-selected { background-color: alpha(@accent_bg_color, 0.16); }
  #|
