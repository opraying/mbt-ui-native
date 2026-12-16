name = "opraying/ui-native"

version = "0.14.18"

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
  "opraying/ui@0.6.1",
  "opraying/caps@0.4.2",
  "opraying/caps-ui@0.1.0",
  "opraying/ui-core@0.1.0",
  "opraying/ui-runtime@0.1.0",
  "opraying/ui-host@0.1.69",
  "opraying/devtools@0.2.15",
  "opraying/host-value@0.3.0",
  "opraying/ui-kit@0.7.33",
  "opraying/reactive@0.1.8",
  "opraying/reconciler@0.1.8",
  "opraying/taffy@0.3.17",
  "opraying/tailwind@0.5.13",
  "opraying/fabric@0.5.26",
  "opraying/motion@0.3.10",
  "opraying/objc2@0.9.9",
  "opraying/linux@0.1.14",
  "opraying/jni@0.1.15",
  "opraying/win32@0.1.21",
  "opraying/js@0.2.3",
}
