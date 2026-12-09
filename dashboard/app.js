// The flick-bench dashboard: reads results/index.json and the result files it
// lists, and renders the latest run of the chosen runner and Flick version.

const $ = (id) => document.getElementById(id);
const esc = (s) => String(s).replace(/[&<>"]/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" })[c]);
const fmt = (ms) => (ms == null ? "—" : ms >= 1000 ? `${(ms / 1000).toFixed(2)} s` : `${ms.toFixed(1)} ms`);
// Windows counts CPU time in 15.6 ms ticks (`cpu_coarse`): use wall time there.
const headline = (r) => (r.threads != null || r.runs?.some((s) => s.cpu_coarse) ? r.min_wall_ms : r.min_cpu_ms);
const good = (r) => r.status === "ok" || r.status === "unverified";
const implKey = (r) => (r.lang === "rust" || r.variant === "default" ? r.lang : `${r.lang} ${r.variant}`);
const geomean = (xs) => Math.exp(xs.reduce((a, x) => a + Math.log(x), 0) / xs.length);

let index = { runs: [] };
const cache = new Map();

async function load(file) {
  if (!cache.has(file)) cache.set(file, fetch(`results/${file}`).then((r) => r.json()));
  return cache.get(file);
}

function options(select, values, keep) {
  select.innerHTML = values.map((v) => `<option>${esc(v)}</option>`).join("");
  if (values.includes(keep)) select.value = keep;
}

function ratios(doc, scale, level) {
  const rows = doc.rows.filter((r) => r.scale === scale && r.level === level && good(r));
  const out = [];
  for (const r of rows) {
    const base = rows.find((b) => b.task === r.task && b.lang === "rust" && b.threads === r.threads);
    const t = headline(r);
    const b = base && headline(base);
    if (t && b) out.push({ ...r, ratio: t / b });
  }
  return out;
}

function barChart(entries, max) {
  const lmax = Math.log10(Math.max(max, 10));
  const rows = entries
    .map(({ name, value, flick, note }) => {
      const w = Math.max(1, (Math.log10(Math.max(value, 1)) / lmax) * 100);
      return `<tr><td>${esc(name)}</td><td class="num">${value.toFixed(2)}×</td>
        <td class="barcell"><div class="bar${flick ? " flick" : ""}" style="width:${w}%"></div></td>
        <td class="muted">${esc(note ?? "")}</td></tr>`;
    })
    .join("");
  return `<div class="scroll"><table><thead><tr><th>Implementation</th><th>× Rust</th><th></th><th></th></tr></thead><tbody>${rows}</tbody></table></div>`;
}

function renderOverall(doc, scale, level) {
  const by = new Map();
  for (const r of ratios(doc, scale, level).filter((r) => r.threads == null && r.lang !== "rust")) {
    (by.get(implKey(r)) ?? by.set(implKey(r), []).get(implKey(r))).push(r.ratio);
  }
  const entries = [...by]
    .map(([name, xs]) => ({ name, value: geomean(xs), flick: name.startsWith("flick"), note: `${xs.length} tasks` }))
    .sort((a, b) => a.value - b.value);
  $("overall").innerHTML = entries.length
    ? barChart(entries, Math.max(...entries.map((e) => e.value)))
    : `<p class="muted">No comparable rows for this selection.</p>`;
}

function renderNs(doc) {
  const items = Object.entries(doc.vm_ns_per_instr ?? {});
  $("ns").innerHTML = items.length
    ? `<div class="scroll"><table><thead><tr><th>Task / level</th><th>ns per instruction</th></tr></thead><tbody>${items
        .map(([k, v]) => `<tr><td>${esc(k)}</td><td class="num">${v.toFixed(1)}</td></tr>`)
        .join("")}</tbody></table></div>`
    : `<p class="muted">Needs a run with both bench and bench2 scales.</p>`;
}

function renderTasks(doc, scale, level) {
  const all = ratios(doc, scale, level);
  const html = (doc.tasks ?? [])
    .map((task) => {
      const rows = doc.rows.filter((r) => r.task === task.id && r.scale === scale && r.level === level);
      if (!rows.length) return "";
      const max = Math.max(1.01, ...all.filter((r) => r.task === task.id).map((r) => r.ratio));
      const body = rows
        .sort((a, b) => (headline(a) ?? Infinity) - (headline(b) ?? Infinity))
        .map((r) => {
          const ratio = all.find((x) => x === r || (x.task === r.task && x.lang === r.lang && x.variant === r.variant && x.threads === r.threads))?.ratio;
          const w = ratio ? Math.max(1, (Math.log10(Math.max(ratio, 1)) / Math.log10(Math.max(max, 10))) * 100) : 0;
          const rss = Math.max(0, ...r.runs.map((s) => s.max_rss_kib)) / 1024;
          return `<tr><td>${esc(implKey(r))}</td><td class="num">${r.threads ?? "—"}</td>
            <td class="num">${fmt(headline(r))}</td><td class="num">${ratio ? ratio.toFixed(2) + "×" : "—"}</td>
            <td class="barcell"><div class="bar${r.lang === "flick" ? " flick" : ""}" style="width:${w}%"></div></td>
            <td class="num">${rss ? rss.toFixed(1) : "—"}</td>
            <td class="status-${esc(r.status)}" title="${esc(r.note)}">${esc(r.status)}</td></tr>`;
        })
        .join("");
      const link = task.source ? ` · <a href="${esc(task.source)}">source</a>` : "";
      return `<div class="card"><h3>${esc(task.id)}: ${esc(task.title)}</h3>
        <p class="muted">class ${esc(task.class)} · <a href="https://github.com/bondiano/flick-bench/tree/main/tasks/${esc(task.id)}">spec</a>${link}</p>
        <div class="scroll"><table><thead><tr><th>Implementation</th><th>Threads</th><th>Time</th><th>× Rust</th><th></th><th>RSS MiB</th><th>Status</th></tr></thead>
        <tbody>${body}</tbody></table></div></div>`;
    })
    .join("");
  $("tasks").innerHTML = html || `<p class="muted">No rows for this selection.</p>`;
}

async function renderHistory(runner, flickKind, scale, level) {
  const runs = index.runs.filter((r) => r.runner === runner && r.flick.includes(flickKind));
  const series = new Map();
  for (const run of runs) {
    const doc = await load(run.file);
    const by = new Map();
    for (const r of ratios(doc, scale, level).filter((r) => r.lang === "flick" && r.threads == null)) {
      (by.get(r.variant) ?? by.set(r.variant, []).get(r.variant)).push(r.ratio);
    }
    for (const [variant, xs] of by) (series.get(variant) ?? series.set(variant, []).get(variant)).push([run.unix_time, geomean(xs)]);
  }
  if (!series.size) {
    $("history").innerHTML = `<p class="muted">No history yet.</p>`;
    return;
  }
  const pts = [...series.values()].flat();
  const [t0, t1] = [Math.min(...pts.map((p) => p[0])), Math.max(...pts.map((p) => p[0]))];
  const vmax = Math.log10(Math.max(10, ...pts.map((p) => p[1])));
  const W = 720, H = 220, L = 40, B = 24;
  const x = (t) => L + (t1 === t0 ? (W - L) / 2 : ((t - t0) / (t1 - t0)) * (W - L - 8));
  const y = (v) => H - B - (Math.log10(Math.max(v, 1)) / vmax) * (H - B - 8);
  const colours = ["var(--flick)", "var(--bar)", "var(--ok)", "var(--warn)", "var(--muted)"];
  const lines = [...series]
    .map(([variant, ps], i) => {
      const d = ps.map((p, j) => `${j ? "L" : "M"}${x(p[0]).toFixed(1)},${y(p[1]).toFixed(1)}`).join("");
      const last = ps[ps.length - 1];
      return `<path d="${d}" fill="none" stroke="${colours[i % colours.length]}" stroke-width="2"/>
        <text x="${x(last[0]) - 4}" y="${y(last[1]) - 6}" text-anchor="end">${esc(variant)} ${last[1].toFixed(1)}×</text>`;
    })
    .join("");
  const ticks = [1, 10, 100, 1000].filter((v) => Math.log10(v) <= vmax)
    .map((v) => `<line class="grid" x1="${L}" x2="${W}" y1="${y(v)}" y2="${y(v)}"/><text x="${L - 6}" y="${y(v) + 4}" text-anchor="end">${v}×</text>`)
    .join("");
  $("history").innerHTML = `<div class="scroll"><svg viewBox="0 0 ${W} ${H}" width="100%" role="img" aria-label="Flick ratio to Rust over time">${ticks}${lines}</svg></div>`;
}

async function render() {
  const runner = $("runner").value;
  const kinds = [...new Set(index.runs.filter((r) => r.runner === runner).map((r) => (r.flick.includes("(main") ? "main" : "release")))];
  options($("flick"), kinds, $("flick").value);
  const kind = $("flick").value;
  const run = index.runs.filter((r) => r.runner === runner && r.flick.includes(`(${kind}`)).at(-1);
  if (!run) return;
  const doc = await load(run.file);
  const [scale, level] = [$("scale").value, $("level").value];
  $("run-info").textContent = `${run.date} · ${run.flick} · ${run.cpu}, ${run.cores} cores · commit ${run.commit}`;
  renderOverall(doc, scale, level);
  renderNs(doc);
  renderTasks(doc, scale, level);
  await renderHistory(runner, `(${kind}`, scale, level);
}

async function main() {
  try {
    index = await (await fetch("results/index.json")).json();
  } catch {
    index = { runs: [] };
  }
  if (!index.runs.length) {
    $("run-info").textContent = "No results published yet.";
    return;
  }
  options($("runner"), [...new Set(index.runs.map((r) => r.runner))], "ubuntu-latest");
  for (const id of ["runner", "flick", "scale", "level"]) $(id).addEventListener("change", render);
  await render();
}

main();
