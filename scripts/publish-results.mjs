// Merges the result files of one bench run (one per runner × Flick × task
// shard, downloaded as artifacts) into one file per runner and Flick version
// under results/<runner>/ of the `results` branch worktree, and rebuilds
// results/index.json, which the dashboard reads.
//
//   node scripts/publish-results.mjs <artifacts-dir> <results-worktree>
import { mkdirSync, readFileSync, readdirSync, statSync, writeFileSync, existsSync } from "node:fs";
import path from "node:path";

const [artifacts, worktree] = process.argv.slice(2);
if (!artifacts || !worktree) {
  console.error("usage: publish-results.mjs <artifacts-dir> <results-worktree>");
  process.exit(2);
}

const files = (dir) =>
  // no shard uploaded anything (every measure job skipped or failed early)
  !existsSync(dir) ? [] : readdirSync(dir).flatMap((name) => {
    const full = path.join(dir, name);
    return statSync(full).isDirectory() ? files(full) : full.endsWith(".json") ? [full] : [];
  });

const flickOf = (doc) => doc.toolchains?.versions?.flick ?? "none";
const slug = (text) => text.toLowerCase().replace(/[^a-z0-9.]+/g, "-").replace(/^-|-$/g, "").slice(0, 60);

const groups = new Map();
for (const file of files(artifacts)) {
  const doc = JSON.parse(readFileSync(file, "utf8"));
  if (doc.schema !== 1) continue;
  const key = `${doc.machine.runner}\u0000${flickOf(doc)}`;
  const group = groups.get(key);
  if (!group) {
    groups.set(key, { ...doc, rows: [...doc.rows], tasks: [...(doc.tasks ?? [])] });
    continue;
  }
  group.rows.push(...doc.rows);
  group.unix_time = Math.max(group.unix_time, doc.unix_time);
  Object.assign(group.vm_ns_per_instr, doc.vm_ns_per_instr);
  Object.assign(group.toolchains.versions, doc.toolchains.versions);
  for (const t of doc.tasks ?? []) if (!group.tasks.some((g) => g.id === t.id)) group.tasks.push(t);
}

const root = path.join(worktree, "results");
const indexPath = path.join(root, "index.json");
const index = existsSync(indexPath) ? JSON.parse(readFileSync(indexPath, "utf8")) : { runs: [] };
const run = process.env.GITHUB_RUN_ID ?? String(Date.now());
for (const doc of groups.values()) {
  const date = new Date(doc.unix_time * 1000).toISOString().slice(0, 10);
  const rel = `${doc.machine.runner}/${date}-${slug(flickOf(doc))}-${run}.json`;
  mkdirSync(path.join(root, doc.machine.runner), { recursive: true });
  writeFileSync(path.join(root, rel), JSON.stringify(doc));
  index.runs.push({
    file: rel,
    runner: doc.machine.runner,
    flick: flickOf(doc),
    date,
    unix_time: doc.unix_time,
    commit: doc.commit,
    cpu: doc.machine.cpu,
    cores: doc.machine.cores,
  });
  console.log(`wrote ${rel} (${doc.rows.length} rows)`);
}
index.runs.sort((a, b) => a.unix_time - b.unix_time);
mkdirSync(root, { recursive: true });
writeFileSync(indexPath, JSON.stringify(index, null, 1));
