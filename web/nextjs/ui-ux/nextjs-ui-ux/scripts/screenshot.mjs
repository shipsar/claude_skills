#!/usr/bin/env node
// Take review screenshots of a page at phone and desktop widths.
//
// Usage:
//   node scripts/screenshot.mjs <url-or-file> [out-dir]
//
// Examples:
//   node scripts/screenshot.mjs http://localhost:3000 shots
//   node scripts/screenshot.mjs ./out/index.html shots
//
// Writes, for each width (375, 768, 1440):
//   <out-dir>/<width>-first.png   the first screen, what a visitor sees before scrolling
//   <out-dir>/<width>-full.png    the whole page
// plus <width>-dark-first.png with prefers-color-scheme: dark, and
// 375-reduced-full.png with prefers-reduced-motion: reduce.
//
// Needs Playwright: `npm i -D playwright && npx playwright install chromium`.
// If you already have a Playwright, Chrome DevTools or browser MCP server, you can
// use it instead; take the same set of shots.

import { mkdir } from "node:fs/promises";
import { resolve } from "node:path";
import { pathToFileURL } from "node:url";

const [target, outDir = "screenshots"] = process.argv.slice(2);
if (!target) {
  console.error("Usage: node scripts/screenshot.mjs <url-or-file> [out-dir]");
  process.exit(2);
}

let chromium;
try {
  ({ chromium } = await import("playwright"));
} catch {
  console.error("Playwright is not installed. Run: npm i -D playwright && npx playwright install chromium");
  process.exit(2);
}

const url = /^https?:\/\//.test(target) ? target : pathToFileURL(resolve(target)).href;
const widths = [
  { width: 375, height: 812 },
  { width: 768, height: 1024 },
  { width: 1440, height: 900 },
];

await mkdir(outDir, { recursive: true });
const browser = await chromium.launch();

async function shoot(viewport, name, options = {}) {
  const context = await browser.newContext({ viewport, deviceScaleFactor: 1, ...options });
  const page = await context.newPage();
  const messages = [];
  page.on("console", (m) => { if (m.type() === "error" || m.type() === "warning") messages.push(m.text()); });
  page.on("pageerror", (e) => messages.push(String(e)));
  await page.goto(url, { waitUntil: "networkidle" });
  await page.evaluate(() => document.fonts && document.fonts.ready);
  // Let entrance animations settle so the shot shows the resting state.
  await page.waitForTimeout(1200);
  await page.screenshot({ path: `${outDir}/${name}-first.png` });
  await page.screenshot({ path: `${outDir}/${name}-full.png`, fullPage: true });
  const overflow = await page.evaluate(() => document.documentElement.scrollWidth > window.innerWidth);
  await context.close();
  return { name, overflow, messages };
}

const results = [];
for (const v of widths) results.push(await shoot(v, String(v.width)));
results.push(await shoot(widths[0], "375-dark", { colorScheme: "dark" }));
results.push(await shoot(widths[2], "1440-dark", { colorScheme: "dark" }));
results.push(await shoot(widths[0], "375-reduced", { reducedMotion: "reduce" }));
await browser.close();

for (const r of results) {
  const notes = [];
  if (r.overflow) notes.push("HORIZONTAL OVERFLOW");
  if (r.messages.length) notes.push(`${r.messages.length} console error(s): ${r.messages.slice(0, 3).join(" | ")}`);
  console.log(`${r.name}: ${notes.length ? notes.join("; ") : "ok"}`);
}
console.log(`Screenshots written to ${resolve(outDir)}`);
