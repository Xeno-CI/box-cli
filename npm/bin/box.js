#!/usr/bin/env node
// @xenoci/box on npm: runs the box CLI, downloading it on first use.
//
// The CLI is one static binary served from https://xenoci.com/download/<version>/ (the same files install.sh takes).
// This wrapper asks for the latest version, downloads the build for this OS and CPU, checks it against that version's
// SHA256SUMS, keeps it in ~/.cache/box/bin/<version>/ and runs it with the same arguments, stdin, stdout and exit code,
// so `npx -y @xenoci/box mcp` works as an MCP server. Offline, it runs the newest version it already has.
//
// Everything the wrapper prints goes to stderr: on stdout an MCP client expects protocol messages only.
"use strict";

const crypto = require("crypto");
const fs = require("fs");
const os = require("os");
const path = require("path");
const { spawn } = require("child_process");

const ORIGIN = (process.env.BOX_ORIGIN || "https://xenoci.com").replace(/\/+$/, "");
const CACHE = process.env.BOX_CACHE_DIR || path.join(process.env.XDG_CACHE_HOME || path.join(os.homedir(), ".cache"), "box");
const BIN_DIR = path.join(CACHE, "bin");

function target() {
  const plat = { darwin: "darwin", linux: "linux" }[process.platform];
  const arch = { x64: "x86_64", arm64: "arm64" }[process.arch];
  if (!plat || !arch || (plat === "darwin" && arch !== "arm64")) {
    throw new Error(`box runs on Linux (x64, arm64) and Apple silicon Macs, not ${process.platform} ${process.arch}`);
  }
  return `box-${plat}-${arch}`;
}

async function get(url, timeoutMs) {
  const res = await fetch(url, { signal: AbortSignal.timeout(timeoutMs), headers: { "user-agent": "box-npm" } });
  if (!res.ok) throw new Error(`${url}: ${res.status} ${res.statusText}`);
  return Buffer.from(await res.arrayBuffer());
}

function newestCached(name) {
  let dirs = [];
  try {
    dirs = fs.readdirSync(BIN_DIR).filter((v) => fs.existsSync(path.join(BIN_DIR, v, name)));
  } catch {}
  dirs.sort((a, b) => a.localeCompare(b, undefined, { numeric: true }));
  return dirs.length ? path.join(BIN_DIR, dirs[dirs.length - 1], name) : null;
}

async function binary() {
  const name = target();
  let version = process.env.BOX_VERSION;
  if (!version) {
    try {
      version = (await get(`${ORIGIN}/download/latest`, 5000)).toString().trim();
    } catch (e) {
      const cached = newestCached(name);
      if (cached) return cached;
      throw new Error(`could not reach ${ORIGIN} to download box: ${e.message}`);
    }
  }
  if (!/^[0-9A-Za-z.+-]+$/.test(version)) throw new Error(`unexpected version ${JSON.stringify(version)}`);
  const file = path.join(BIN_DIR, version, name);
  if (fs.existsSync(file)) return file;

  process.stderr.write(`box: downloading box ${version} for ${name.slice(4)}\n`);
  const base = `${ORIGIN}/download/${version}`;
  const [bin, sums] = await Promise.all([get(`${base}/${name}`, 120000), get(`${base}/SHA256SUMS`, 15000)]);
  const want = sums
    .toString()
    .split("\n")
    .map((l) => l.trim().split(/\s+/))
    .find(([, f]) => f === name || f === `*${name}`);
  const got = crypto.createHash("sha256").update(bin).digest("hex");
  if (!want || want[0] !== got) throw new Error(`checksum mismatch for ${name}; not running it`);

  fs.mkdirSync(path.dirname(file), { recursive: true });
  const tmp = `${file}.${process.pid}.tmp`;
  fs.writeFileSync(tmp, bin, { mode: 0o755 });
  fs.renameSync(tmp, file); // atomic: a second process never runs half a file
  return file;
}

binary()
  .then((file) => {
    const child = spawn(file, process.argv.slice(2), { stdio: "inherit" });
    for (const sig of ["SIGINT", "SIGTERM", "SIGHUP"]) process.on(sig, () => child.kill(sig));
    child.on("exit", (code, signal) => process.exit(signal ? 128 + (os.constants.signals[signal] || 0) : code ?? 0));
    child.on("error", (e) => {
      process.stderr.write(`box: ${e.message}\n`);
      process.exit(2);
    });
  })
  .catch((e) => {
    process.stderr.write(`box: ${e.message}\n`);
    process.exit(e.message.startsWith("box runs on") ? 2 : 3);
  });
