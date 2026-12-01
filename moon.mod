name = "opraying/ui-native"

version = "0.3.0"

repository = "https://github.com/opraying/mbt-ui-native"

readme = "README.md"

license = "Apache-2.0"

keywords = [
  "ui",
  "native",
  "appkit",
  "gtk4",
  "dom",
  "reactive",
  "tea",
  "moonbit",
]

preferred_target = "native"

supported_targets = "native+js"

description = "Effect UI Native: semantic native UI DSL, LIS keyed reconciler with controlled-widget guards, zero-VDOM reactive bindings, animations, gestures, native router, Virtualizer lists, and headless testing host"

import {
  "opraying/ui@0.4.0",
  "opraying/reactive@0.1.0",
  "opraying/reconciler@0.1.0",
  "opraying/taffy@0.3.0",
  "opraying/objc2@0.1.4",
  "opraying/linux@0.1.5",
  "opraying/js@0.2.0",
}
