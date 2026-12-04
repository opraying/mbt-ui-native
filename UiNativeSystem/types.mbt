///|
/// Semantic OS-native control size & bezel descriptors for standalone platform
/// controls (`opraying/ui-native/UiNativeSystem`).
///
/// Unlike `UiNative` styled primitives, `UiNativeSystem` widgets do NOT accept
/// Tailwind `class` strings — they are scheduled through the exact same
/// `UiNativeReconciler` + `@Taffy.LayoutTree` + `FabricStyle` pipeline with
/// `ChromeMode::System`, leaving visual chrome rendering to AppKit, UIKit,
/// Android Views, GTK4, and Win32.

///|
#derive(Eq, Debug)
pub(all) enum SystemControlSize {
  Mini
  Small
  Regular
  Large
}

///|
pub impl Show for SystemControlSize with fn output(self, logger) {
  match self {
    Mini => logger.write_string("Mini")
    Small => logger.write_string("Small")
    Regular => logger.write_string("Regular")
    Large => logger.write_string("Large")
  }
}

///|
pub fn SystemControlSize::to_fabric(
  self : SystemControlSize,
) -> @FabricStyle.ControlSize {
  match self {
    Mini => Mini
    Small => Small
    Regular => Regular
    Large => Large
  }
}

///|
#derive(Eq, Debug)
pub(all) enum SystemBezel {
  Automatic
  Push
  AccentPush
  DestructivePush
  Glass
  Capsule
  Toolbar
  Accessory
  Inline
  Borderless
  Filled
  Tinted
  Gray
  Plain
}

///|
pub impl Show for SystemBezel with fn output(self, logger) {
  match self {
    Automatic => logger.write_string("Automatic")
    Push => logger.write_string("Push")
    AccentPush => logger.write_string("AccentPush")
    DestructivePush => logger.write_string("DestructivePush")
    Glass => logger.write_string("Glass")
    Capsule => logger.write_string("Capsule")
    Toolbar => logger.write_string("Toolbar")
    Accessory => logger.write_string("Accessory")
    Inline => logger.write_string("Inline")
    Borderless => logger.write_string("Borderless")
    Filled => logger.write_string("Filled")
    Tinted => logger.write_string("Tinted")
    Gray => logger.write_string("Gray")
    Plain => logger.write_string("Plain")
  }
}

///|
pub fn SystemBezel::to_fabric(
  self : SystemBezel,
) -> @FabricStyle.SystemButtonBezel {
  match self {
    Automatic | Push | Gray => Push
    AccentPush | Filled => AccentPush
    DestructivePush => DestructivePush
    Glass | Tinted => Glass
    Capsule | Accessory | Inline => Capsule
    Toolbar => Toolbar
    Borderless | Plain => Borderless
  }
}

///|
fn SystemBezel::to_variant_token(self : SystemBezel) -> String? {
  match self {
    Automatic | Push => None
    AccentPush | Filled => Some("accent")
    DestructivePush => Some("destructive")
    Glass | Tinted => Some("glass")
    Capsule | Accessory | Inline => Some("capsule")
    Toolbar => Some("toolbar")
    Borderless | Plain => Some("borderless")
    Gray => Some("secondary")
  }
}

///|
fn system_chrome_wire(
  kind : @FabricStyle.SystemWidgetKind,
  control_size : SystemControlSize?,
) -> String {
  let sz : @FabricStyle.ControlSize? = match control_size {
    Some(s) => Some(s.to_fabric())
    None => None
  }
  @UiNative.encode_chrome_mode(
    @FabricStyle.ChromeMode::System(
      @FabricStyle.SystemChromeSpec::new(kind, control_size?=sz),
    ),
  )
}
