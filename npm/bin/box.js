#!/usr/bin/env node
"use strict";

const fs = require("fs");
const os = require("os");
const path = require("path");
const { spawn } = require("child_process");

const EXIT_UNSUPPORTED = 2;

function binaryName() {
  const { platform, arch } = process;
  const cpu = arch === "x64" ? "x86_64" : arch === "arm64" ? "arm64" : null;
  if (!cpu) return { unsupported: `this CPU is not supported (${arch}); box runs on x64 and arm64` };
  if (platform === "linux") return `box-linux-${cpu}`;
  if (platform === "darwin") return `box-darwin-${cpu}`;
  if (platform === "win32") return `box-windows-${cpu}.exe`;
  return { unsupported: `this OS is not supported (${platform}); box runs on Windows, Linux and macOS` };
}

function main() {
  const name = binaryName();
  if (typeof name !== "string") {
    process.stderr.write(`box: ${name.unsupported}\n`);
    return process.exit(EXIT_UNSUPPORTED);
  }
  const file = path.join(__dirname, "..", "vendor", name);
  try {
    if (process.platform !== "win32" && !(fs.statSync(file).mode & 0o111)) fs.chmodSync(file, 0o755);
    else fs.statSync(file);
  } catch (e) {
    process.stderr.write(`box: ${file} is missing from this @xenoci/box install (${e.code || e.message}); reinstall it with npm install -g @xenoci/box@latest\n`);
    return process.exit(3);
  }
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
