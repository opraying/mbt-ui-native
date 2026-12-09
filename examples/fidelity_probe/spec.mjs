// Fidelity probe spec: the SAME class strings are rendered by the browser (CSS compiled
// by opraying/tailwind TailwindSheet) and by UiNative on a native backend; compare.mjs
// diffs every `id` rect (relative to its case root). t: box | label | p.
const L = (id, c, x) => ({ t: "label", id, c, x });
const P = (id, c, x) => ({ t: "p", id, c, x });
const B = (id, c, k = []) => ({ t: "box", id, c, k });
const LOREM = "One DesignSystemSpec drives everything below — colors, spacing, radii, corner curve, borders, type, elevation, durations, and springs.";
const sizes = ["text-xs", "text-sm", "text-base", "text-lg", "text-xl", "text-2xl", "text-3xl", "text-4xl", "text-[9px]", "text-[11px]", "text-[10.5px]"];
const weights = ["font-normal", "font-medium", "font-semibold", "font-bold"];

export const cases = [
  { id: "type-size", w: 600, k: sizes.map((s, i) => L("ts" + i, s, "Design System Hamburg 0123")) },
  { id: "type-weight", w: 600, k: weights.map((s, i) => L("tw" + i, "text-sm " + s, "Design System Hamburg 0123")) },
  { id: "type-mono", w: 600, k: [L("tm0", "text-xs font-mono", "#6750A4 · 4.5:1"), L("tm1", "text-sm font-mono font-semibold", "opraying/colors"), L("tm2", "text-[10px] font-mono", "Joyful Tactile · tactile · halftone")] },
  { id: "type-leading", w: 600, k: ["leading-none", "leading-tight", "leading-snug", "leading-normal", "leading-relaxed", "leading-6"].map((s, i) => L("tl" + i, "text-sm " + s, "Design System Hamburg")) },
  { id: "type-tracking", w: 600, k: ["tracking-tight", "tracking-normal", "tracking-wide", "tracking-wider", "tracking-widest"].map((s, i) => L("tt" + i, "text-[11px] font-semibold " + s, "DESIGN SYSTEM PROGRAM")) },
  { id: "type-transform", w: 600, k: [L("tu0", "text-[11px] font-semibold uppercase tracking-wider", "Signature styles"), L("tu1", "text-sm lowercase", "HOLT Families"), L("tu2", "text-sm capitalize", "badges and status")] },
  { id: "type-wrap", w: 320, k: [P("tp0", "text-sm", LOREM), P("tp1", "text-xs leading-relaxed", LOREM), P("tp2", "text-base leading-snug", LOREM), L("tp3", "text-sm truncate", LOREM), P("tp4", "text-sm line-clamp-2", LOREM)] },
  { id: "type-inherit", w: 320, k: [B("ti0", "flex flex-col text-xs leading-relaxed font-semibold tracking-wide", [L("ti1", "", "Inherited label"), P("ti2", "", "Inherited paragraph text")]), B("ti3", "flex flex-col text-lg", [L("ti4", "font-mono", "Inherited size")])] },
  { id: "box-padding", w: 400, k: [
    B("bp0", "flex flex-col p-4", [L("bp0a", "text-sm", "p-4")]),
    B("bp1", "flex flex-col px-3 py-1.5", [L("bp1a", "text-xs", "px-3 py-1.5")]),
    B("bp2", "flex flex-col p-5 border", [L("bp2a", "text-sm", "p-5 border")]),
    B("bp3", "flex flex-col p-2 border-2", [L("bp3a", "text-sm", "p-2 border-2")]),
    B("bp4", "flex flex-col pt-1 pb-3 pl-2 pr-6 border-l-4", [L("bp4a", "text-sm", "mixed")]),
  ] },
  { id: "flex-row", w: 480, k: [
    B("fr0", "flex flex-row gap-2", [L("fr0a", "text-sm", "Alpha"), L("fr0b", "text-sm", "Beta"), L("fr0c", "text-sm", "Gamma")]),
    B("fr1", "flex flex-row items-center justify-between gap-2", [L("fr1a", "text-lg font-bold", "Title"), L("fr1b", "text-xs font-mono", "light")]),
    B("fr2", "flex flex-row gap-2", [B("fr2a", "flex-1 min-w-0 h-12 border", []), B("fr2b", "flex-1 min-w-0 h-12 border", []), B("fr2c", "flex-[1.35] min-w-0 h-12 border", [])]),
    B("fr3", "flex flex-row items-baseline gap-2", [L("fr3a", "text-2xl font-bold", "12/12"), L("fr3b", "text-xs", "PASS")]),
    B("fr4", "flex flex-row items-center gap-1.5", [B("fr4a", "w-2 h-2 rounded-full shrink-0", []), L("fr4b", "text-xs truncate flex-1 min-w-0", LOREM), L("fr4c", "text-xs shrink-0", "end")]),
    B("fr5", "flex flex-row items-start gap-3", [B("fr5a", "w-10 h-10 shrink-0", []), B("fr5b", "flex flex-col gap-1 flex-1 min-w-0", [L("fr5c", "text-sm font-semibold", "Heading"), P("fr5d", "text-xs", LOREM)])]),
    B("fr6", "flex flex-row items-center justify-end gap-2", [L("fr6a", "text-sm", "Cancel"), L("fr6b", "text-sm", "OK")]),
    B("fr7", "flex flex-row items-stretch gap-2 h-16", [B("fr7a", "w-10", []), B("fr7b", "flex flex-col justify-end flex-1", [L("fr7c", "text-xs", "bottom")]), B("fr7d", "flex flex-col justify-center w-20", [L("fr7e", "text-xs", "mid")])]),
  ] },
  { id: "flex-wrap", w: 300, k: [
    B("fw0", "flex flex-row flex-wrap gap-1.5", ["light", "aa", "pill · circular", "150 / 250 / 400ms", "solver-driven palette", "4px grid"].map((x, i) => B("fw0_" + i, "flex items-center px-2 py-0.5 border rounded-full", [L("fw0l" + i, "text-[11px] font-semibold", x)]))),
    B("fw1", "flex flex-row flex-wrap items-center gap-2 pt-1", ["Primary", "Secondary", "Outline", "Ghost", "Delete"].map((x, i) => B("fw1_" + i, "flex items-center justify-center px-4 py-2 rounded-full", [L("fw1l" + i, "text-sm font-medium", x)]))),
  ] },
  { id: "flex-col", w: 360, k: [
    B("fc0", "flex flex-col gap-2.5 p-5 border", [L("fc0a", "text-[11px] font-semibold tracking-widest", "DESIGN SYSTEM PROGRAM"), L("fc0b", "text-2xl font-bold tracking-tight", "Material 3 · Material Tonal"), P("fc0c", "text-sm", LOREM)]),
    B("fc1", "flex flex-col items-center gap-1 p-3", [L("fc1a", "text-sm", "centered"), L("fc1b", "text-xs", "also centered, longer")]),
    B("fc2", "flex flex-col items-start gap-1", [L("fc2a", "text-sm", "start"), B("fc2b", "flex px-2 py-0.5 border", [L("fc2c", "text-xs", "hug")])]),
    B("fc3", "flex flex-col h-24 justify-between p-2", [L("fc3a", "text-[9px] font-semibold", "label"), L("fc3b", "text-[9px] font-mono", "#fdf7ff")]),
    B("fc4", "flex flex-col h-20 justify-end p-2.5", [L("fc4a", "text-xs font-mono", "canvas")]),
  ] },
  { id: "grid", w: 480, k: [
    B("g0", "grid grid-cols-3 gap-1.5", ["Save", "Save copy", "Share link"].map((x, i) => B("g0_" + i, "flex items-center justify-center px-2 py-1.5 border rounded-lg", [L("g0l" + i, "text-[11px] font-semibold", x)]))),
    B("g1", "grid grid-cols-2 gap-3", [0, 1, 2, 3].map((i) => B("g1_" + i, "flex flex-col p-3 border", [L("g1l" + i, "text-sm", "Cell " + i)]))),
    B("g2", "grid grid-cols-4 gap-4", [0, 1, 2, 3].map((i) => B("g2_" + i, "flex flex-col gap-1 p-4 border rounded-xl", [L("g2a" + i, "text-xs", "WCAG Audit"), L("g2b" + i, "text-xl font-bold font-mono", "12/12")]))),
  ] },
  { id: "sizing", w: 480, k: [
    B("sz0", "flex flex-row gap-2", [B("sz0a", "w-24 h-8", []), B("sz0b", "w-1/2 h-8", []), B("sz0c", "size-8", [])]),
    B("sz1", "flex flex-col w-full max-w-[240px] p-2 border", [P("sz1a", "text-xs", LOREM)]),
    B("sz2", "flex flex-col min-h-[80px] p-2", [L("sz2a", "text-xs", "min-h")]),
    B("sz3", "flex flex-row", [B("sz3a", "flex flex-col ml-auto px-2", [L("sz3b", "text-xs", "ml-auto")])]),
    B("sz4", "flex flex-row gap-2", [B("sz4a", "flex flex-col w-28 shrink-0", [L("sz4b", "text-xs truncate", "A very long label that must truncate")]), L("sz4c", "text-xs flex-1 min-w-0 truncate", LOREM)]),
  ] },
  { id: "visual-shadow", w: 620, k: [
    B("vs0", "flex flex-row gap-6 p-6 bg-[#f4f1f8]", [
      B("vs0a", "w-24 h-16 rounded-xl bg-white shadow-sm", []), B("vs0b", "w-24 h-16 rounded-xl bg-white shadow-md", []),
      B("vs0c", "w-24 h-16 rounded-xl bg-white shadow-lg", []), B("vs0d", "w-24 h-16 rounded-xl bg-white shadow-xl", []), B("vs0e", "w-24 h-16 rounded-xl bg-white shadow-2xl", []),
    ]),
    B("vs1", "flex flex-row gap-6 p-6 bg-[#f4f1f8]", [
      B("vs1a", "w-24 h-16 rounded-2xl bg-[#f3edf7] border border-[#cac4d0] shadow-[0_1px_2px_0_#00000033,0_1px_3px_1px_#0000001a]", []),
      B("vs1b", "w-24 h-16 rounded-xl bg-white shadow-[0_8px_0_0_#1b1b1f]", []),
      B("vs1c", "w-24 h-16 rounded-xl bg-white shadow-[4px_4px_0_0_#ff3ea5]", []),
      B("vs1d", "w-24 h-16 rounded-xl bg-white shadow-[inset_0_2px_4px_0_#00000040]", []),
      B("vs1e", "w-24 h-16 rounded-xl bg-[#6750a4] shadow-[inset_0_1px_0_0_#ffffff99,0_1px_2px_0_#0000004d]", []),
    ]),
    B("vs2", "flex flex-row gap-6 p-6 bg-[#f4f1f8]", [
      B("vs2a", "w-24 h-16 rounded-xl bg-white ring-2 ring-[#6750a4]", []), B("vs2b", "w-24 h-16 rounded-xl bg-white ring-1 ring-black/10 shadow-md", []),
      B("vs2c", "w-24 h-16 rounded-xl bg-white outline-2 outline-[#b4271f] outline-offset-2", []), B("vs2d", "w-24 h-16 rounded-full bg-white border-2 border-[#1b6d24]", []),
      B("vs2e", "w-24 h-16 rounded-xl bg-white border border-[#cac4d0] ring-2 ring-[#6750a4] ring-offset-2", []),
    ]),
    B("vs3", "flex flex-row gap-6 p-6 bg-[#f4f1f8]", [
      B("vs3a", "w-24 h-16 rounded-t-xl bg-white border-b-4 border-[#6750a4]", []), B("vs3b", "w-24 h-16 bg-white border-l-4 border-[#b4271f]", []),
      B("vs3c", "w-24 h-16 rounded-xl bg-linear-to-r from-[#6750a4] to-[#ff3ea5]", []), B("vs3d", "w-24 h-16 rounded-xl bg-[#6750a4] opacity-50", []),
      B("vs3e", "w-24 h-16 rounded-xl overflow-hidden bg-white border border-[#cac4d0] flex flex-col", [B("vs3f", "h-6 bg-[#6750a4]", [])]),
    ]),
    B("vs4", "flex flex-row gap-6 p-6 bg-[#f4f1f8]", [
      B("vs4a", "w-24 h-16 shrink-0 rounded-xl overflow-hidden bg-white shadow-lg flex flex-col", [B("vs4b", "h-6 bg-[#6750a4]", [])]),
      B("vs4c", "w-24 h-16 shrink-0 rounded-xl overflow-hidden bg-white shadow-[4px_4px_0_0_#ff3ea5] flex flex-col", [B("vs4d", "h-6 bg-[#1b6d24]", [])]),
      B("vs4e", "w-24 h-16 shrink-0 rounded-xl bg-white shadow-[0_4px_8px_rgba(0,0,0,0.2)]", []),
      B("vs4f", "w-24 h-16 shrink-0 rounded-full bg-white border-2 border-[#1b6d24]", []),
    ]),
  ] },
  { id: "composite", w: 520, k: [
    B("cp0", "flex flex-row items-center gap-2", [
      B("cp0a", "inline-flex items-center px-2 py-0.5 rounded-full border", [L("cp0b", "text-[11px] font-semibold", "TailwindSheet: 1125 rules")]),
      B("cp0c", "inline-flex items-center justify-center h-9 px-4 rounded-full", [L("cp0d", "text-sm font-medium", "Export to HOLT")]),
      B("cp0e", "inline-flex items-center justify-center h-8 px-3 rounded-md border", [L("cp0f", "text-xs font-semibold", "Small")]),
    ]),
    B("cp1", "flex flex-col rounded-xl border shadow-xs", [
      B("cp1a", "w-full flex flex-row items-center justify-between gap-2 px-3 py-2.5", [
        B("cp1b", "flex flex-row items-center gap-2 min-w-0", [B("cp1c", "w-5 h-5 rounded-md shrink-0", []), L("cp1d", "text-xs font-semibold tracking-tight truncate", "Appearance & Solver")]),
        L("cp1e", "text-[10px] font-mono", "AA · text 4.5:1"),
      ]),
      B("cp1f", "px-3 pb-3 pt-0.5 flex flex-col gap-2.5", [L("cp1g", "text-[11px] font-medium", "Contrast target"), P("cp1h", "text-[11px] leading-snug", "No saved themes yet. “Save” keeps this theme in your browser library.")]),
    ]),
    B("cp2", "flex flex-col gap-1.5", [L("cp2a", "text-sm font-medium", "Workspace name"), B("cp2b", "flex flex-row items-center h-10 px-3 rounded-full border", [L("cp2c", "text-sm", "herdr-moonbit-migration")]), L("cp2d", "text-xs", "Managed by your organization.")]),
  ] },
  { id: "layout-min", w: 520, k: [
    B("lm0", "flex flex-row min-h-[200px] w-full", [
      B("lm0n", "w-[120px] bg-[#eeeeee]", []),
      B("lm0c", "flex flex-col min-w-0 flex-1 bg-white", [
        B("lm0h", "h-12 px-5 border-b flex flex-row items-center", [L("lm0t", "text-sm font-semibold truncate", "Fix on-color solver")]),
        B("lm0m", "flex-1 p-5 flex flex-col gap-4 max-h-[560px]", [
          B("lm0b", "self-end max-w-[80%] px-4 py-2.5 rounded-xl bg-[#6750a4]", [P("lm0bp", "text-sm text-white", LOREM)]),
          B("lm0r", "flex flex-row gap-3 max-w-[92%]", [
            B("lm0i", "w-7 h-7 rounded-lg border shrink-0", []),
            B("lm0x", "flex flex-col gap-3 min-w-0 flex-1", [
              P("lm0p", "text-sm", LOREM),
              B("lm0k", "p-3.5 rounded-xl border flex flex-col gap-2.5", [L("lm0l", "text-xs font-semibold uppercase tracking-wider", "Plan"), P("lm0q", "text-sm", LOREM)]),
            ]),
          ]),
        ]),
        B("lm0f", "p-3 border-t flex flex-col", [L("lm0g", "text-xs", "composer")]),
      ]),
    ]),
    B("lm1", "flex flex-col w-[300px] border", [
      B("lm1a", "flex-1 p-3 flex flex-col gap-2 max-h-[400px]", [P("lm1p", "text-sm", LOREM), P("lm1q", "text-sm", LOREM)]),
      B("lm1b", "h-8 bg-[#eeeeee]", []),
    ]),
    B("lm2", "relative w-40 h-10 rounded-full bg-[#eeeeee]", [B("lm2a", "absolute left-0 top-2 bottom-2 w-0.5 rounded-full bg-[#6750a4]", [])]),
    B("lm3", "flex flex-row items-center gap-2", [L("lm3a", "text-xs", "Net volume"), B("lm3b", "flex px-1.5 py-0.5 -my-[3px] rounded border", [L("lm3c", "text-[10.5px] font-medium", "+18.4%")])]),
    L("lm4", "text-[11px] leading-[1.3333]", "Unitless leading"),
    B("lm5", "flex flex-row items-center -space-x-1", [B("lm5d0", "w-3 h-3 rounded-full border bg-[#6750a4]", []), B("lm5d1", "w-3 h-3 rounded-full border bg-[#6750a4]", []), B("lm5d2", "w-3 h-3 rounded-full border bg-[#6750a4]", []), B("lm5d3", "w-3 h-3 rounded-full border bg-[#6750a4]", []), B("lm5d4", "w-3 h-3 rounded-full border bg-[#6750a4]", [])]),
    B("lm6", "w-[300px]", [P("lm6p", "text-[11px] leading-snug", LOREM)]),
    B("lm7", "flex flex-col text-xs", [L("lm7a", "text-[10.5px]", "Length inherited"), L("lm7b", "", "Plain inherited")]),
    B("lm7r", "flex flex-col text-sm leading-snug", [L("lm7c", "text-[11px]", "Ratio inherited")]),
    B("lm8", "flex flex-row flex-wrap items-start gap-1.5", [
      B("lm8a", "inline-flex items-center px-2 py-0.5 rounded-full border", [L("lm8b", "text-[11px] font-semibold", "TailwindSheet: 1125 rules")]),
      B("lm8c", "inline-flex items-center px-2 py-0.5 rounded-full border", [L("lm8d", "text-[11px] font-mono", "compute 30.4 ms")]),
      B("lm8e", "flex px-2 py-1.5 rounded-lg border", [L("lm8f", "text-[11px] font-semibold", "Save copy")]),
    ]),
    B("lm9", "grid grid-cols-2 gap-6 w-full", [
      B("lm9a", "flex flex-col border", [P("lm9p", "text-sm", LOREM), L("lm9l", "text-xs", "after")]),
      B("lm9b", "flex flex-col border", [B("lm9w", "flex flex-row flex-wrap gap-2", ["Alpha release", "Beta channel", "Gamma ray", "Delta force", "Epsilon"].map((t, i) => B("lm9w" + i, "flex px-2 py-1 border", [L("lm9t" + i, "text-xs", t)]))), L("lm9m", "text-xs", "after")]),
    ]),
    B("lma", "flex flex-row w-full", [L("lma0", "w-1/3 text-xs text-left", "left"), L("lma1", "w-1/3 text-xs text-center", "center"), L("lma2", "w-1/3 text-xs text-right", "right")]),
  ] },
  { id: "layout-grid", w: 520, k: [
    B("lg0", "flex flex-col border", [
      B("lg0g", "grid grid-cols-12 gap-8", [
        B("lg0a", "col-span-5 flex flex-col gap-4 min-w-0", [L("lg0t", "text-2xl font-bold", "Material Tonal"), P("lg0p", "text-sm", LOREM)]),
        B("lg0b", "col-span-7 h-10 bg-[#eeeeee]", []),
      ]),
    ]),
    B("lg1", "w-[400px] flex flex-col border", [B("lg1a", "p-8 flex flex-col", [P("lg1p", "text-sm", LOREM)])]),
    B("lg2", "w-[400px] flex flex-col border", [B("lg2a", "p-4 flex flex-row gap-3", [B("lg2i", "w-5 h-5 shrink-0 bg-[#6750a4]", []), B("lg2w", "flex flex-row flex-wrap gap-1 min-w-0", ["Deploy", "finished", "with", "three", "warnings", "about", "contrast", "targets", "in", "dark", "mode"].map((t, i) => L("lg2t" + i, "text-sm", t)))])]),
    B("lg3", "grid grid-cols-8 gap-2 w-full", [0, 1, 2].map((i) => B("lg3c" + i, "flex flex-col items-center gap-1", [B("lg3s" + i, "w-full aspect-square bg-[#6750a4]", []), L("lg3l" + i, "text-[10px]", "r" + i)]))),
    B("lg4", "flex flex-col divide-y w-[300px]", [0, 1, 2].map((i) => B("lg4r" + i, "flex flex-row py-2", [L("lg4l" + i, "text-sm", "Row " + i)]))),
    B("lg5", "w-[400px] flex flex-col", [B("lg5a", "max-w-prose flex flex-row flex-wrap items-baseline gap-x-1", ["One", "DesignSystemSpec", "drives", "everything", "below", "colors", "spacing", "radii", "corner", "curve", "borders", "type"].map((t, i) => L("lg5t" + i, i == 1 ? "text-xs font-mono" : "text-sm", t)))]),
  ] },
];
