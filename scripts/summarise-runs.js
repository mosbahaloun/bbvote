#!/usr/bin/env node
// Usage: node scripts/summarise-runs.js [runsDir] [outFile]
// Reads the repeated-run files in results/runs/ (top level only):
//   e2e_C<C>_run<k>.json   copies of results/e2e_C<C>.json after each
//                          `MIX=1 npx hardhat test test/election.test.js`
//   mix_run<k>.json        timing stats of each `npx hardhat test test/mix.test.js`
// For every timing field: n, mean, sample standard deviation (n-1), min, max (ms).
// For every gas field: whether the value is identical in all runs; fields that
// differ are listed in gasDiffers.
// Note: each e2e file holds per-run means (a field measured n times in one run
// is stored as its mean), so the statistics are over the run means.
const fs = require("fs");
const path = require("path");

const ROOT = path.join(__dirname, "..");
const dir = path.resolve(process.argv[2] || path.join(ROOT, "results/runs"));
const outFile = path.resolve(process.argv[3] || path.join(ROOT, "results/repeat_summary.json"));

function stats(values) {
  const n = values.length;
  const mean = values.reduce((a, b) => a + b, 0) / n;
  const sd = n > 1 ? Math.sqrt(values.reduce((a, b) => a + (b - mean) ** 2, 0) / (n - 1)) : null;
  return { n, mean, sd, min: Math.min(...values), max: Math.max(...values), values };
}

// collect { key -> [values in run order] } from a list of objects
function collect(objs, pick) {
  const out = {};
  objs.forEach((o, i) => {
    for (const [k, v] of Object.entries(pick(o) || {})) {
      (out[k] = out[k] || Array(objs.length).fill(undefined))[i] = v;
    }
  });
  return out;
}

const files = fs.readdirSync(dir).filter((f) => fs.statSync(path.join(dir, f)).isFile());
const runNo = (f) => Number(f.match(/_run(\d+)\.json$/)[1]);
const load = (f) => JSON.parse(fs.readFileSync(path.join(dir, f), "utf8"));

const summary = { generated: new Date().toISOString(), runsDir: path.relative(ROOT, dir), e2e: {}, mix: null };

// ---- e2e runs, grouped by C
const byC = {};
for (const f of files) {
  const m = f.match(/^e2e_C(\d+)_run(\d+)\.json$/);
  if (m) (byC[m[1]] = byC[m[1]] || []).push(f);
}
for (const C of Object.keys(byC).sort((a, b) => a - b)) {
  const fs_ = byC[C].sort((a, b) => runNo(a) - runNo(b));
  const runs = fs_.map(load);
  const timing = {};
  for (const [k, vals] of Object.entries(collect(runs, (r) => r.ms))) {
    const present = vals.filter((v) => v !== undefined);
    timing[k] = { ...stats(present.map((v) => v.mean)), samplesPerRun: present.map((v) => v.n), missingInRuns: vals.length - present.length };
  }
  const gas = {};
  const gasDiffers = [];
  for (const [k, vals] of Object.entries(collect(runs, (r) => r.gas))) {
    const means = vals.map((v) => (v === undefined ? null : v.mean));
    const identical = means.every((v) => v !== null && v === means[0]);
    gas[k] = { identical, value: identical ? means[0] : null, values: means, nPerRun: vals.map((v) => (v ? v.n : null)) };
    if (!identical) gasDiffers.push(k);
  }
  summary.e2e[C] = { runs: fs_, timingUnit: "ms", timing, gas, gasDiffers };
}

// ---- mix.test.js runs
const mixFiles = files.filter((f) => /^mix_run\d+\.json$/.test(f)).sort((a, b) => runNo(a) - runNo(b));
if (mixFiles.length) {
  const runs = mixFiles.map(load);
  const timing = {};
  for (const [k, vals] of Object.entries(collect(runs, (r) => r.ms))) timing[k] = stats(vals.filter((v) => v !== undefined));
  // non-timing stats (ballot counts etc.) should also be identical
  const otherDiffers = [];
  for (const [k, vals] of Object.entries(collect(runs, (r) => { const { ms, ...rest } = r.stats || {}; return rest; }))) {
    if (!vals.every((v) => JSON.stringify(v) === JSON.stringify(vals[0]))) otherDiffers.push(k);
  }
  summary.mix = { runs: mixFiles, timingUnit: "ms", timing, otherStatsDiffer: otherDiffers };
}

fs.writeFileSync(outFile, JSON.stringify(summary, null, 2));
for (const [C, s] of Object.entries(summary.e2e)) {
  console.log(`C=${C}: ${s.runs.length} runs, ${Object.keys(s.timing).length} timing fields, gas fields that differ: ${s.gasDiffers.length ? s.gasDiffers.join("; ") : "none"}`);
}
if (summary.mix) console.log(`mix: ${summary.mix.runs.length} runs, ${Object.keys(summary.mix.timing).join(", ")}`);
console.log(`written ${path.relative(ROOT, outFile)}`);
