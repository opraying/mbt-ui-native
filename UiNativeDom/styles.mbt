///|
/// Map an SF Symbol name (or freedesktop icon name) to a crisp Unicode glyph
/// for zero-dependency semantic HTML5 rendering in Web browsers.
pub fn sf_symbol_to_glyph(symbol : String) -> String {
  match symbol {
    "" => ""
    "plus" | "plus.circle" | "plus.circle.fill" | "list-add-symbolic" => "+"
    "minus" | "minus.circle" | "minus.circle.fill" | "list-remove-symbolic" =>
      "−"
    "xmark" | "xmark.circle" | "xmark.circle.fill" | "window-close-symbolic" =>
      "✕"
    "checkmark"
    | "checkmark.circle"
    | "checkmark.circle.fill"
    | "object-select-symbolic" => "✓"
    "chevron.left" | "arrow.left" | "go-previous-symbolic" => "‹"
    "chevron.right" | "arrow.right" | "go-next-symbolic" => "›"
    "chevron.up" | "arrow.up" | "go-up-symbolic" => "⌃"
    "chevron.down" | "arrow.down" | "go-down-symbolic" => "⌄"
    "arrow.clockwise"
    | "arrow.triangle.2.circlepath"
    | "view-refresh-symbolic" => "↻"
    "magnifyingglass" | "system-search-symbolic" => "⌕"
    "line.3.horizontal" | "sidebar.left" | "open-menu-symbolic" => "☰"
    "ellipsis" | "ellipsis.circle" | "view-more-symbolic" => "⋯"
    "slider.horizontal.3" | "preferences-other-symbolic" => "☰"
    "gear" | "gearshape" | "gearshape.fill" | "emblem-system-symbolic" => "⚙"
    "doc" | "doc.text" | "doc.text.fill" | "text-x-generic-symbolic" => "📄"
    "doc.on.doc" | "doc.on.clipboard" | "edit-copy-symbolic" => "⧉"
    "folder" | "folder.fill" | "folder-symbolic" => "📁"
    "trash" | "trash.fill" | "user-trash-symbolic" => "🗑"
    "pencil" | "square.and.pencil" | "document-edit-symbolic" => "✎"
    "pin" | "pin.fill" | "view-pin-symbolic" => "📌"
    "bookmark" | "bookmark.fill" | "user-bookmarks-symbolic" => "🔖"
    "star" | "star.fill" | "starred-symbolic" => "★"
    "heart" | "heart.fill" | "emblem-favorite-symbolic" => "♥"
    "tag" | "tag.fill" | "mail-label-symbolic" => "🏷"
    "tray" | "tray.fill" | "tray.full" | "mail-inbox-symbolic" => "📥"
    "bell" | "bell.fill" => "🔔"
    "envelope" | "envelope.fill" => "✉"
    "person" | "person.fill" | "person.circle" => "👤"
    "info.circle" | "info.circle.fill" => "ⓘ"
    "exclamationmark.triangle" | "exclamationmark.triangle.fill" => "⚠"
    "exclamationmark.circle" | "exclamationmark.octagon" => "⊘"
    "questionmark.circle" => "?"
    "lock" | "lock.fill" => "🔒"
    "lock.open" | "lock.open.fill" => "🔓"
    "sun.max" | "sun.max.fill" => "☀"
    "moon" | "moon.fill" => "☾"
    "sparkles" | "wand.and.stars" => "✦"
    "bolt" | "bolt.fill" => "⚡"
    "clock" | "clock.fill" => "◷"
    "calendar" => "📅"
    "globe" => "🌐"
    "house" | "house.fill" => "⌂"
    "terminal" | "chevron.left.forwardslash.chevron.right" => ">_"
    "list.bullet" | "checklist" => "≡"
    "square.grid.2x2" => "⊞"
    _ => "•"
  }
}

///|
const DOM_STYLE_ELEMENT_ID : String = "opraying-ui-native-dom-styles"

///|
/// Default responsive light/dark CSS theme variables and accessible styles for
/// `DomNativeSurface`.
const DOM_THEME_CSS : String =
  #|:root {
  #|  --uin-font-sans: -apple-system, BlinkMacSystemFont, "SF Pro Text", "Inter", "Segoe UI", Roboto, sans-serif;
  #|  --uin-font-mono: ui-monospace, "SF Mono", Menlo, Consolas, monospace;
  #|  --uin-bg-window: #f5f5f7;
  #|  --uin-bg-sidebar: rgba(242, 242, 247, 0.88);
  #|  --uin-bg-toolbar: rgba(255, 255, 255, 0.82);
  #|  --uin-bg-card: #ffffff;
  #|  --uin-bg-subtle: rgba(0, 0, 0, 0.04);
  #|  --uin-bg-selected: rgba(0, 122, 255, 0.14);
  #|  --uin-bg-banner: rgba(0, 122, 255, 0.10);
  #|  --uin-bg-popover: #ffffff;
  #|  --uin-fg-primary: #1d1d1f;
  #|  --uin-fg-secondary: #6e6e73;
  #|  --uin-fg-tertiary: #8e8e93;
  #|  --uin-accent: #007aff;
  #|  --uin-blue: #007aff;
  #|  --uin-green: #28a745;
  #|  --uin-orange: #ff9500;
  #|  --uin-teal: #30b0c7;
  #|  --uin-purple: #af52de;
  #|  --uin-pink: #ff2d55;
  #|  --uin-danger: #ff3b30;
  #|  --uin-border: rgba(0, 0, 0, 0.12);
  #|  --uin-control-bg: #ffffff;
  #|  --uin-control-hover: rgba(0, 0, 0, 0.05);
  #|  --uin-shadow-card: 0 1px 2px rgba(0, 0, 0, 0.06);
  #|  --uin-shadow-popover: 0 10px 30px rgba(0, 0, 0, 0.16), 0 1px 4px rgba(0, 0, 0, 0.08);
  #|}
  #|@media (prefers-color-scheme: dark) {
  #|  :root:not([data-uin-theme="light"]) {
  #|    --uin-bg-window: #1c1c1e;
  #|    --uin-bg-sidebar: rgba(36, 36, 38, 0.92);
  #|    --uin-bg-toolbar: rgba(44, 44, 46, 0.86);
  #|    --uin-bg-card: #2c2c2e;
  #|    --uin-bg-subtle: rgba(255, 255, 255, 0.06);
  #|    --uin-bg-selected: rgba(10, 132, 255, 0.24);
  #|    --uin-bg-banner: rgba(10, 132, 255, 0.18);
  #|    --uin-bg-popover: #2c2c2e;
  #|    --uin-fg-primary: #f5f5f7;
  #|    --uin-fg-secondary: #aeaeb2;
  #|    --uin-fg-tertiary: #8e8e93;
  #|    --uin-accent: #0a84ff;
  #|    --uin-blue: #0a84ff;
  #|    --uin-green: #30d158;
  #|    --uin-orange: #ff9f0a;
  #|    --uin-teal: #40c8e0;
  #|    --uin-purple: #bf5af2;
  #|    --uin-pink: #ff375f;
  #|    --uin-danger: #ff453a;
  #|    --uin-border: rgba(255, 255, 255, 0.14);
  #|    --uin-control-bg: #3a3a3c;
  #|    --uin-control-hover: rgba(255, 255, 255, 0.08);
  #|    --uin-shadow-card: 0 1px 3px rgba(0, 0, 0, 0.35);
  #|    --uin-shadow-popover: 0 12px 32px rgba(0, 0, 0, 0.50), 0 1px 4px rgba(0, 0, 0, 0.30);
  #|  }
  #|}
  #|[data-uin-theme="dark"] {
  #|  --uin-bg-window: #1c1c1e;
  #|  --uin-bg-sidebar: rgba(36, 36, 38, 0.92);
  #|  --uin-bg-toolbar: rgba(44, 44, 46, 0.86);
  #|  --uin-bg-card: #2c2c2e;
  #|  --uin-bg-subtle: rgba(255, 255, 255, 0.06);
  #|  --uin-bg-selected: rgba(10, 132, 255, 0.24);
  #|  --uin-bg-banner: rgba(10, 132, 255, 0.18);
  #|  --uin-bg-popover: #2c2c2e;
  #|  --uin-fg-primary: #f5f5f7;
  #|  --uin-fg-secondary: #aeaeb2;
  #|  --uin-fg-tertiary: #8e8e93;
  #|  --uin-accent: #0a84ff;
  #|  --uin-blue: #0a84ff;
  #|  --uin-green: #30d158;
  #|  --uin-orange: #ff9f0a;
  #|  --uin-teal: #40c8e0;
  #|  --uin-purple: #bf5af2;
  #|  --uin-pink: #ff375f;
  #|  --uin-danger: #ff453a;
  #|  --uin-border: rgba(255, 255, 255, 0.14);
  #|  --uin-control-bg: #3a3a3c;
  #|  --uin-control-hover: rgba(255, 255, 255, 0.08);
  #|  --uin-shadow-card: 0 1px 3px rgba(0, 0, 0, 0.35);
  #|  --uin-shadow-popover: 0 12px 32px rgba(0, 0, 0, 0.50), 0 1px 4px rgba(0, 0, 0, 0.30);
  #|}
  #|.uin-root {
  #|  font-family: var(--uin-font-sans);
  #|  font-size: 13px;
  #|  line-height: 1.4;
  #|  color: var(--uin-fg-primary);
  #|  background: var(--uin-bg-window);
  #|  box-sizing: border-box;
  #|  display: flex;
  #|  flex-direction: column;
  #|}
  #|.uin-root *, .uin-root *::before, .uin-root *::after { box-sizing: border-box; }
  #|.uin-vstack { display: flex; flex-direction: column; min-width: 0; min-height: 0; }
  #|.uin-hstack { display: flex; flex-direction: row; align-items: center; min-width: 0; min-height: 0; }
  #|.uin-zstack { position: relative; display: grid; min-width: 0; min-height: 0; }
  #|.uin-zstack > * { grid-area: 1 / 1; }
  #|.uin-grid { display: grid; min-width: 0; min-height: 0; }
  #|.uin-scroll { display: flex; flex-direction: column; overflow-y: auto; overflow-x: hidden; min-width: 0; min-height: 0; }
  #|.uin-scroll-horizontal { flex-direction: row; overflow-x: auto; overflow-y: hidden; }
  #|.uin-spacer { flex: 1 1 auto; pointer-events: none; }
  #|.uin-divider { border: 0; margin: 0; align-self: stretch; background: var(--uin-border); height: 1px; width: auto; flex-shrink: 0; }
  #|.uin-divider-vertical { width: 1px; height: auto; }
  #|.uin-surface-window { background: var(--uin-bg-window); }
  #|.uin-surface-sidebar { background: var(--uin-bg-sidebar); }
  #|.uin-surface-toolbar { background: var(--uin-bg-toolbar); border-bottom: 1px solid var(--uin-border); }
  #|.uin-surface-card { background: var(--uin-bg-card); border-radius: 10px; box-shadow: var(--uin-shadow-card); }
  #|.uin-surface-subtle-card { background: var(--uin-bg-subtle); border-radius: 8px; }
  #|.uin-surface-selected-row { background: var(--uin-bg-selected); border-radius: 7px; }
  #|.uin-surface-banner { background: var(--uin-bg-banner); border-radius: 8px; }
  #|.uin-surface-popover { background: var(--uin-bg-popover); border-radius: 10px; box-shadow: var(--uin-shadow-popover); }
  #|.uin-border { border: 1px solid var(--uin-border); }
  #|.uin-label { display: inline-block; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
  #|.uin-paragraph { margin: 0; white-space: pre-wrap; word-break: break-word; }
  #|.uin-role-hero-title { font-size: 24px; font-weight: 700; letter-spacing: -0.02em; }
  #|.uin-role-title { font-size: 18px; font-weight: 600; letter-spacing: -0.01em; }
  #|.uin-role-section-header { font-size: 11px; font-weight: 600; text-transform: uppercase; letter-spacing: 0.04em; color: var(--uin-fg-secondary); }
  #|.uin-role-body { font-size: 13px; font-weight: 400; }
  #|.uin-role-caption { font-size: 11px; font-weight: 400; color: var(--uin-fg-secondary); }
  #|.uin-role-mono { font-family: var(--uin-font-mono); font-size: 12px; }
  #|.uin-color-primary { color: var(--uin-fg-primary); }
  #|.uin-color-secondary { color: var(--uin-fg-secondary); }
  #|.uin-color-tertiary { color: var(--uin-fg-tertiary); }
  #|.uin-color-accent { color: var(--uin-accent); }
  #|.uin-color-blue { color: var(--uin-blue); }
  #|.uin-color-green { color: var(--uin-green); }
  #|.uin-color-orange { color: var(--uin-orange); }
  #|.uin-color-teal { color: var(--uin-teal); }
  #|.uin-color-purple { color: var(--uin-purple); }
  #|.uin-color-pink { color: var(--uin-pink); }
  #|.uin-color-danger { color: var(--uin-danger); }
  #|.uin-icon { display: inline-flex; align-items: center; justify-content: center; flex-shrink: 0; line-height: 1; font-size: 14px; }
  #|.uin-button { display: inline-flex; align-items: center; justify-content: center; gap: 6px; padding: 5px 12px; border-radius: 7px; border: 1px solid var(--uin-border); background: var(--uin-control-bg); color: var(--uin-fg-primary); font: inherit; font-weight: 500; cursor: pointer; }
  #|.uin-button:hover:not(:disabled) { background: var(--uin-control-hover); }
  #|.uin-button:disabled { opacity: 0.45; cursor: default; }
  #|.uin-button-accent { background: var(--uin-accent); border-color: transparent; color: #ffffff; }
  #|.uin-button-accent:hover:not(:disabled) { filter: brightness(1.06); background: var(--uin-accent); }
  #|.uin-button-danger { background: var(--uin-danger); border-color: transparent; color: #ffffff; }
  #|.uin-button-plain { background: transparent; border-color: transparent; }
  #|.uin-row-button { display: flex; flex-direction: row; align-items: center; width: 100%; border: 0; background: transparent; color: inherit; font: inherit; text-align: left; padding: 6px 8px; border-radius: 7px; cursor: pointer; }
  #|.uin-row-button:hover:not(:disabled) { background: var(--uin-control-hover); }
  #|.uin-row-button-selected { background: var(--uin-bg-selected); }
  #|.uin-checkbox { display: inline-flex; align-items: center; gap: 6px; cursor: pointer; user-select: none; }
  #|.uin-checkbox input { accent-color: var(--uin-accent); }
  #|.uin-switch { display: inline-flex; align-items: center; gap: 8px; cursor: pointer; user-select: none; }
  #|.uin-switch input { accent-color: var(--uin-accent); width: 32px; height: 18px; cursor: pointer; }
  #|.uin-segmented { display: inline-flex; padding: 2px; border-radius: 8px; background: var(--uin-bg-subtle); border: 1px solid var(--uin-border); gap: 2px; }
  #|.uin-segmented-item { border: 0; background: transparent; color: var(--uin-fg-primary); font: inherit; font-weight: 500; padding: 4px 10px; border-radius: 6px; cursor: pointer; }
  #|.uin-segmented-item[aria-checked="true"] { background: var(--uin-bg-card); box-shadow: 0 1px 2px rgba(0, 0, 0, 0.12); }
  #|.uin-popover-wrap, .uin-menu-wrap { position: relative; display: inline-flex; flex-direction: column; }
  #|.uin-popover-panel, .uin-menu-popup { position: absolute; top: calc(100% + 6px); left: 0; z-index: 1000; background: var(--uin-bg-popover); border: 1px solid var(--uin-border); border-radius: 10px; box-shadow: var(--uin-shadow-popover); padding: 8px; min-width: 160px; display: flex; flex-direction: column; gap: 4px; }
  #|.uin-popover-panel[hidden], .uin-menu-popup[hidden] { display: none; }
  #|.uin-menu-item { border: 0; background: transparent; color: var(--uin-fg-primary); font: inherit; text-align: left; padding: 6px 10px; border-radius: 6px; cursor: pointer; }
  #|.uin-menu-item:hover { background: var(--uin-bg-selected); }
  #|.uin-input { font: inherit; color: var(--uin-fg-primary); background: var(--uin-control-bg); border: 1px solid var(--uin-border); border-radius: 7px; padding: 5px 10px; min-width: 0; outline: none; }
  #|.uin-input:focus { border-color: var(--uin-accent); box-shadow: 0 0 0 2px rgba(0, 122, 255, 0.22); }
  #|.uin-slider { accent-color: var(--uin-accent); cursor: pointer; }
  #|.uin-progress { accent-color: var(--uin-accent); height: 8px; border-radius: 4px; }
  #|
