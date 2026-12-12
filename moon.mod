name = "opraying/ui-native"

version = "0.14.16"

repository = "https://github.com/opraying/mbt-ui-native"

readme = "README.md"

license = "Apache-2.0"

keywords = [
  "ui",
  "native",
  "appkit",
  "uikit",
  "ios",
  "gtk4",
  "android",
  "jni",
  "win32",
  "windows",
  "dom",
  "motion",
  "reactive",
  "tea",
  "moonbit",
]

preferred_target = "native"

supported_targets = "native+js"

description = "Native UI hosts for opraying/ui: semantic native UI DSL, LIS keyed reconciler with controlled-widget guards, zero-VDOM reactive bindings, animations, gestures, native router, Virtualizer lists, headless testing host, compositor motion bridges (UiMotionAppKit/UIKit/Dom/Sampler), and 6 native/web backends (AppKit, UIKit/iOS, GTK4, Android/JNI, Win32, DOM)"

import {
  "opraying/ui@0.6.0",
  "opraying/ui-host@0.1.67",
  "opraying/host-value@0.3.0",
  "opraying/ui-kit@0.7.31",
  "opraying/o11y@0.3.2",
  "opraying/reactive@0.1.7",
  "opraying/reconciler@0.1.7",
  "opraying/taffy@0.3.16",
  "opraying/tailwind@0.5.12",
  "opraying/fabric@0.5.25",
  "opraying/motion@0.3.8",
  "opraying/objc2@0.9.7",
  "opraying/linux@0.1.12",
  "opraying/jni@0.1.13",
  "opraying/win32@0.1.19",
  "opraying/js@0.2.2",
}
