name = "opraying/ui-native"

version = "0.9.8"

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
  "opraying/ui@0.5.3",
  "opraying/reactive@0.1.3",
  "opraying/reconciler@0.1.3",
  "opraying/taffy@0.3.4",
  "opraying/tailwind@0.3.8",
  "opraying/fabric@0.5.4",
  "opraying/colors@0.2.0",
  "opraying/motion@0.3.5",
  "opraying/objc2@0.6.2",
  "opraying/linux@0.1.11",
  "opraying/jni@0.1.12",
  "opraying/win32@0.1.17",
  "opraying/js@0.2.2",
}
