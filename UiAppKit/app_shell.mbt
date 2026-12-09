///|
/// High-level macOS AppKit application shell helpers: vibrant chromeless
/// window construction, standard menu bar with Appearance & `⌘R` State Snapshot
/// Reload, and one-line `mount_window` entry point.

///|
/// Create a centered macOS `NSWindow` with optional chromeless full-bleed
/// titlebar and behind-window vibrancy (`NSVisualEffectView`). The requested
/// size is capped to the main screen's visible frame unless `fit_screen=false`.
pub fn make_vibrant_window(
  title~ : String,
  width~ : Double = 1280.0,
  height~ : Double = 800.0,
  min_width~ : Double = 720.0,
  min_height~ : Double = 480.0,
  chromeless~ : Bool = true,
  fit_screen~ : Bool = true,
) -> @AppKit.NSWindow {
  if !font_smoothing_configured.val {
    set_text_font_smoothing(false)
  }
  let screen_sz = match @AppKit.NSScreen::main_screen() {
    Some(sc) => sc.visible_frame().size
    None => @CoreFoundation.CGSize::new(1440.0, 900.0)
  }
  let max_w = if screen_sz.width > 40.0 {
    screen_sz.width - 40.0
  } else {
    width
  }
  let max_h = if screen_sz.height > 60.0 {
    screen_sz.height - 60.0
  } else {
    height
  }
  // `fit_screen=false` keeps the requested size on a smaller display
  // (reference-size captures, tests).
  let win_w = if !fit_screen || width < max_w { width } else { max_w }
  let win_h = if !fit_screen || height < max_h { height } else { max_h }

  let style = @AppKit.NSWindowStyleMask::titled() |
    @AppKit.NSWindowStyleMask::closable() |
    @AppKit.NSWindowStyleMask::miniaturizable() |
    @AppKit.NSWindowStyleMask::resizable()
  let window = @AppKit.NSWindow::buffered_rect(
    @CoreFoundation.CGRect::new(0.0, 0.0, win_w, win_h),
    style,
  )
  window.set_title(title)
  window.set_content_min_size(
    @CoreFoundation.CGSize::new(min_width, min_height),
  )
  if chromeless {
    window.configure_chromeless_titlebar(
      hidden_titlebar=true,
      transparent=true,
      full_size_content=true,
    )
  }
  let root_container = @AppKit.NSView::with_frame(
    @CoreFoundation.CGRect::new(0.0, 0.0, win_w, win_h),
  )
  window.set_view(view=root_container)
  ignore(@AppKit.install_vibrancy_view(window))
  window.center()
  window
}

///|
/// Switch `app`'s effective appearance (`None` = System, `Some(false)` = Light,
/// `Some(true)` = Dark).
pub fn set_app_appearance(app : @AppKit.NSApplication, dark : Bool?) -> Unit {
  let ap : @AppKit.NSAppearance? = match dark {
    None => None
    Some(false) =>
      @AppKit.NSAppearance::appearance_named("NSAppearanceNameAqua")
    Some(true) =>
      @AppKit.NSAppearance::appearance_named("NSAppearanceNameDarkAqua")
  }
  app.set_appearance(ap)
  let wins = app.windows()
  for i in 0..<wins.len() {
    let opt_win : @AppKit.NSWindow? = wins.get_as(i)
    match opt_win {
      Some(win) => {
        win.as_nsappearancecustomization().set_appearance(ap)
        match win.content_view() {
          Some(cv) => cv.set_needs_display(true)
          None => ()
        }
        win.display_if_needed()
      }
      None => ()
    }
  }
}

///|
/// Install standard macOS menus on `app`:
/// - App menu (`Quit`, `⌘Q`)
/// - Edit menu (`Cut` `⌘X`, `Copy` `⌘C`, `Paste` `⌘V`, `Select All` `⌘A`)
/// - View menu (optional `⌘R` State Snapshot Reload callback + System/Light/Dark Appearance)
///
/// Returns menu action `Subscription`s that the caller should keep alive for
/// the lifetime of the application.
pub fn setup_standard_menus(
  app : @AppKit.NSApplication,
  app_name~ : String = "App",
  on_reload? : () -> Unit,
) -> Array[@Objc2Runtime.Subscription] {
  let subs : Array[@Objc2Runtime.Subscription] = []
  let menu_bar = @AppKit.NSMenu::new()

  let app_item = @AppKit.NSMenuItem::alloc().init_with_title(
    "",
    action=None,
    key_equivalent="",
  )
  let app_menu = @AppKit.NSMenu::new_with_title(app_name)
  ignore(
    app_menu.add_item_with_title(
      "Quit " + app_name,
      action=Some(@Objc2Runtime.sel_register(b"terminate:")),
      key_equivalent="q",
    ),
  )
  app_item.set_submenu(Some(app_menu))
  menu_bar.add_item(app_item)

  let edit_item = @AppKit.NSMenuItem::alloc().init_with_title(
    "Edit",
    action=None,
    key_equivalent="",
  )
  let edit_menu = @AppKit.NSMenu::new_with_title("Edit")
  ignore(
    edit_menu.add_item_with_title(
      "Cut",
      action=Some(@Objc2Runtime.sel_register(b"cut:")),
      key_equivalent="x",
    ),
  )
  ignore(
    edit_menu.add_item_with_title(
      "Copy",
      action=Some(@Objc2Runtime.sel_register(b"copy:")),
      key_equivalent="c",
    ),
  )
  ignore(
    edit_menu.add_item_with_title(
      "Paste",
      action=Some(@Objc2Runtime.sel_register(b"paste:")),
      key_equivalent="v",
    ),
  )
  ignore(
    edit_menu.add_item_with_title(
      "Select All",
      action=Some(@Objc2Runtime.sel_register(b"selectAll:")),
      key_equivalent="a",
    ),
  )
  edit_item.set_submenu(Some(edit_menu))
  menu_bar.add_item(edit_item)

  let view_item = @AppKit.NSMenuItem::alloc().init_with_title(
    "View",
    action=None,
    key_equivalent="",
  )
  let view_menu = @AppKit.NSMenu::new_with_title("View")
  match on_reload {
    Some(reload_fn) => {
      subs.push(
        view_menu.add_action_item(
          "Reload State Snapshot",
          fn(_) { reload_fn() },
          key_equivalent="r",
        ),
      )
      view_menu.add_separator()
    }
    None => ()
  }
  subs.push(
    view_menu.add_action_item("System Appearance", fn(_) {
      set_app_appearance(app, None)
    }),
  )
  subs.push(
    view_menu.add_action_item("Light Appearance", fn(_) {
      set_app_appearance(app, Some(false))
    }),
  )
  subs.push(
    view_menu.add_action_item("Dark Appearance", fn(_) {
      set_app_appearance(app, Some(true))
    }),
  )
  view_item.set_submenu(Some(view_menu))
  menu_bar.add_item(view_item)

  app.set_main_menu(Some(menu_bar))
  subs
}

///|
/// Mount a requirement-free `@Ui.UiComp` directly onto an `NSWindow`, returning
/// the live `(AppKitSurface, MountedNativeRoot)` pair.
///
/// Pass `setup` to register custom views (`surface.define_view(...)`) or
/// configure the surface before the initial component mount runs.
pub fn[Props, Model, Msg] mount_window(
  window : @AppKit.NSWindow,
  comp : @Ui.UiComp[Props, Model, Msg, @Ui.NoEnv],
  props : Props,
  initial_url~ : String = "/",
  hydrated_state? : @json.Json,
  graph? : @Ui.Graph,
  device_hub? : @UiNative.DeviceHub,
  setup? : (AppKitSurface) -> Unit,
) -> (AppKitSurface, @UiNativeReconciler.MountedNativeRoot[Int32, Model, Msg]) {
  let surface = AppKitSurface::new(window)
  match device_hub {
    Some(hub) => surface.attach_device_hub(hub)
    None => ()
  }
  match setup {
    Some(f) => f(surface)
    None => ()
  }
  let root = @UiNativeReconciler.mount_root(
    surface.host_ops(),
    comp,
    props,
    initial_url~,
    hydrated_state?,
    graph?,
    device?=device_hub,
  )
  root.set_dark_mode(surface.is_dark_mode())
  root.set_reduce_motion(@AppKit.is_reduce_motion_enabled())
  root.set_safe_area(@UiNative.Insets::zero())
  surface.add_window_sub(
    surface.root_view.on_effective_appearance_change(fn(_v, is_dark) {
      if !surface.closed {
        surface.sync_device_hub()
        root.set_dark_mode(is_dark)
        root.set_reduce_motion(@AppKit.is_reduce_motion_enabled())
      }
    }),
  )
  surface.add_window_sub(
    @AppKit.NSWorkspace::shared_workspace()
    .notification_center()
    .on_notification(
      "NSWorkspaceAccessibilityDisplayOptionsDidChangeNotification",
      fn(_) {
        if !surface.closed {
          surface.sync_device_hub()
          root.set_reduce_motion(@AppKit.is_reduce_motion_enabled())
          root.set_dark_mode(surface.is_dark_mode())
        }
      },
    ),
  )
  // AppKit focuses the first text field of a window when it first becomes key
  // (select-all highlight included). Like a web page, nothing is focused until
  // the user or the app asks: drop that automatic focus once.
  let auto_focus_cleared = Ref(false)
  surface.add_window_sub(
    @Foundation.NSNotificationCenter::default_center().on_notification(
      @AppKit.ns_window_did_become_key_notification().unwrap_or(
        "NSWindowDidBecomeKeyNotification",
      ),
      object=window.as_nsobject(),
      fn(_) {
        if !auto_focus_cleared.val && !surface.closed {
          auto_focus_cleared.val = true
          if surface.focused_node is None {
            ignore(window.make_first_responder(None))
          }
        }
      },
    ),
  )
  let resize_name = @AppKit.ns_window_did_resize_notification().unwrap_or(
    "NSWindowDidResizeNotification",
  )
  surface.add_window_sub(
    @Foundation.NSNotificationCenter::default_center().on_notification(
      resize_name,
      object=window.as_nsobject(),
      fn(_) {
        if !surface.closed {
          surface.sync_root_frame()
          surface.sync_device_hub()
          root.relayout()
        }
      },
    ),
  )
  surface.add_window_sub(
    @Foundation.NSNotificationCenter::default_center().on_notification(
      "NSWindowDidBecomeKeyNotification",
      object=window.as_nsobject(),
      fn(_) {
        if !surface.closed {
          surface.sync_device_hub()
          root.set_window_active(true)
        }
      },
    ),
  )
  surface.add_window_sub(
    @Foundation.NSNotificationCenter::default_center().on_notification(
      "NSWindowDidResignKeyNotification",
      object=window.as_nsobject(),
      fn(_) {
        if !surface.closed {
          cancel_all_interactive_presses()
          surface.sync_device_hub()
          root.set_window_active(false)
        }
      },
    ),
  )
  (surface, root)
}

///|
/// Match CSS `-webkit-font-smoothing: antialiased` (the Tailwind preflight /
/// design-system default on the Web): plain grayscale antialiasing without
/// CoreText's stem-darkening "font smoothing" pass, which renders every weight
/// visibly heavier than the browser does.
///
/// Sets `AppleFontSmoothing = 0` in the process' volatile argument domain (nothing
/// is persisted; an explicit `-AppleFontSmoothing N` launch argument wins). Must
/// run before the first text is drawn; `make_vibrant_window` calls it for you.
/// Pass `enabled=true` before creating a window to keep AppKit's default look.
pub fn set_text_font_smoothing(enabled : Bool) -> Unit {
  font_smoothing_configured.val = true
  if enabled {
    return
  }
  // CoreText reads the flag through CFPreferences, which consults the volatile
  // argument domain (same as launching with `-AppleFontSmoothing 0`) but not
  // NSUserDefaults' registration domain.
  let defaults = @Foundation.NSUserDefaults::standard_user_defaults()
  let args = @Foundation.NSMutableDictionary::new_with_dictionary(
    defaults.volatile_domain_for_name("NSArgumentDomain").as_nsdictionary(),
  )
  let key = @Foundation.NSString::of("AppleFontSmoothing").as_nsobject()
  if args.as_nsdictionary().object_for_key(key) is Some(_) {
    return
  }
  args.set_object_for_key(
    @Foundation.NSNumber::number_with_integer(0L).as_nsobject(),
    key,
  )
  defaults.set_volatile_domain(
    args.as_nsdictionary(),
    for_name="NSArgumentDomain",
  )
}

///|
let font_smoothing_configured : Ref[Bool] = Ref(false)
