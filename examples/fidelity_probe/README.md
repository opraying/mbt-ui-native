# fidelity_probe

Web ↔ AppKit style/layout fidelity probe. The same Tailwind class strings (`spec.mjs`)
are rendered by a browser (CSS compiled by `opraying/tailwind`) and by `UiAppKit`;
border-box rects and glyph ink boxes are then diffed.

```sh
# 1. generate cases.generated.mbt + probe.html (needs the color-system-studio JS bundle)
node gen.mjs <mbt-tailwind>/examples/color-system-studio/studio.mjs /tmp/probe
# 2. native: prints "RECT id x y w h" lines and captures the composited window
moon build --target native examples/fidelity_probe
./_build/native/debug/build/examples/fidelity_probe/fidelity_probe.exe \
  --scroll-y 0 --screenshot /tmp/probe/native-0.png > /tmp/probe/native-0.txt
# 3. web: open /tmp/probe/probe.html at 640 CSS px wide, dump
#    [...document.querySelectorAll('[data-probe]')] rects to web-0.json (+ 2x screenshot)
# 4. diff
node compare.mjs /tmp/probe/native-0.txt /tmp/probe/web-0.json 1.0   # rects, ±1px
python3 ink.py ...        # glyph ink boxes
python3 sidebyside.py ... # web-over-native crops for one probe id
```
