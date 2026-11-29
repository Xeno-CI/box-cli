#!/usr/bin/env node
// @xenoci/box on npm: the box CLI itself. The package carries the static box binaries for Linux (x64, arm64) and
// Apple silicon Macs in vendor/ (the same files and SHA256SUMS as the release they are named after); this launcher
// runs the one for this OS and CPU with the same arguments, stdin, stdout and exit code, so `npx -y @xenoci/box mcp`
// works as an MCP server. It makes no network call and has no install script: everything comes from the npm registry.
//
// Everything the launcher prints goes to stderr: on stdout an MCP client expects protocol messages only.
"use strict";

const fs = require("fs");
const os = require("os");
const path = require("path");
const { spawn } = require("child_process");

const EXIT_UNSUPPORTED = 2; // the CLI's usage/platform exit code (agent.md: "this OS is not supported", exit 2)

function binaryName() {
  const { platform, arch } = process;
  if (platform === "linux" && (arch === "x64" || arch === "arm64")) return `box-linux-${arch === "x64" ? "x86_64" : "arm64"}`;
  if (platform === "darwin" && arch === "arm64") return "box-darwin-arm64";
  if (platform === "darwin") return { unsupported: "Intel Macs are not supported; box needs a Mac with Apple silicon (arm64)" };
  if (platform === "win32") return { unsupported: "native Windows is not supported; run box inside WSL (Linux)" };
  return { unsupported: `this OS or CPU is not supported (${platform} ${arch}); box runs on Linux (x64, arm64), WSL and Apple silicon Macs` };
}

function main() {
  const name = binaryName();
  if (typeof name !== "string") {
    process.stderr.write(`box: ${name.unsupported}\n`);
    return process.exit(EXIT_UNSUPPORTED);
  }
  const file = path.join(__dirname, "..", "vendor", name);
  try {
    // npm keeps the mode from the tarball, but some installers (an extract with a umask, a copied folder) drop it.
    if (!(fs.statSync(file).mode & 0o111)) fs.chmodSync(file, 0o755);
  } catch (e) {
    process.stderr.write(`box: ${file} is missing from this @xenoci/box install (${e.code || e.message}); reinstall it with npm install -g @xenoci/box@latest\n`);
    return process.exit(3);
  }
  // `box setup` registers MCP servers with the command that started box; under npx that is this launcher, not the
  // binary inside the npx cache (which npm may remove), so say how box was started.
  const env = { ...process.env };
  if (!env.BOX_LAUNCHER && /[\\/]_npx[\\/]/.test(__dirname)) env.BOX_LAUNCHER = "npx -y @xenoci/box";
  const child = spawn(file, process.argv.slice(2), { stdio: "inherit", env });
  for (const sig of ["SIGINT", "SIGTERM", "SIGHUP"]) process.on(sig, () => child.kill(sig));
  child.on("exit", (code, signal) => process.exit(signal ? 128 + (os.constants.signals[signal] || 0) : code ?? 0));
  child.on("error", (e) => {
    process.stderr.write(`box: ${e.message}\n`);
    process.exit(3);
  });
}

main();
