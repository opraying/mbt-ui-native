#!/usr/bin/env node
// Diff native probe rects against browser rects.
// Usage: node compare.mjs <native.txt (RECT lines)> <web.json {id:[x,y,w,h]}> [tolerance=1]
import { readFileSync } from "node:fs";
import { cases } from "./spec.mjs";
const [nativePath, webPath, tolArg] = process.argv.slice(2);
const tol = Number(tolArg ?? 1);
const nat = {};
for (const line of readFileSync(nativePath, "utf8").split("\n")) {
  const m = /^RECT (\S+) (\S+) (\S+) (\S+) (\S+)/.exec(line);
  if (m) nat[m[1]] = m.slice(2).map(Number);
}
const web = JSON.parse(readFileSync(webPath, "utf8"));
const f = (v) => (Math.round(v * 10) / 10).toString().padStart(6);
let bad = 0, total = 0;
const walk = (n, out) => { out.push(n); (n.k || []).forEach((k) => walk(k, out)); return out; };
for (const c of cases) {
  const rid = "case-" + c.id;
  const nr = nat[rid], wr = web[rid];
  const rows = [];
  for (const n of c.k.flatMap((k) => walk(k, []))) {
    total++;
    const a = nat[n.id], b = web[n.id];
    if (!a || !b || !nr || !wr) { rows.push(`  ${n.id.padEnd(8)} MISSING native=${!!a} web=${!!b}`); bad++; continue; }
    const na = [a[0] - nr[0], a[1] - nr[1], a[2], a[3]], wb = [b[0] - wr[0], b[1] - wr[1], b[2], b[3]];
    const d = na.map((v, i) => v - wb[i]);
    if (d.some((v) => Math.abs(v) > tol)) {
      bad++;
      rows.push(`  ${n.id.padEnd(8)} web[${wb.map(f).join("")}] nat[${na.map(f).join("")}] Δ[${d.map(f).join("")}]  ${n.t} "${n.c}"`);
    }
  }
  console.log(`${rows.length ? "✗" : "✓"} ${c.id} (${rows.length} off)`);
  rows.forEach((r) => console.log(r));
}
console.log(`\n${total - bad}/${total} within ±${tol}px`);
process.exit(0);
