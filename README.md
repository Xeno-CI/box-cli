# box CLI

**Build, test and screenshot iOS and Android apps from any machine, with one command.** Your coding agent (Claude Code, Codex, Cursor and others) runs `box build`, `box test` or `box screenshot` from Linux, macOS or WSL; the iOS job runs in Xcode on a real Mac and the result comes back to your terminal.

This repository holds the released `box` binaries, the install script and the issue tracker. The CLI source is not published here.

## Install

| | |
|---|---|
| Paste into your agent | `Set up box with https://xenoci.com/setup` |
| Install yourself | `curl -fsSL https://xenoci.com/install.sh \| sh` |
| Sign in | `box login` (GitHub; your first sign-in comes with $10 of credit) |

`install.sh` (also in this repository) picks the binary for your OS and CPU, checks it against `SHA256SUMS` and puts it at `~/.local/bin/box`. `BOX_VERSION=<version>` pins a version.

Manual download: take `box-linux-x86_64`, `box-linux-arm64` or `box-darwin-arm64` and `SHA256SUMS` from [Releases](https://github.com/Xeno-CI/box-cli/releases), run `sha256sum -c SHA256SUMS --ignore-missing` (macOS: `shasum -a 256 -c SHA256SUMS --ignore-missing`), then `chmod +x` and move it onto your `PATH` as `box`. The files are the same as on `https://xenoci.com/download/<version>/`.

Supported: Linux x86_64 and arm64 (static musl builds), macOS on Apple silicon.

## Commands

| Command | What it does |
|---|---|
| `box build` | build for the simulator (`--device-build`: unsigned Release build for a device) |
| `box test` | build and run tests on a fresh simulator |
| `box screenshot` | launch the app and save a picture |
| `box run` / `box ui` | keep the app open on a simulator and tap, type, swipe or describe the screen |
| `box debug` | launch the app under LLDB and print the stack and variables at breakpoints |
| `box exec` | run a shell command in the project folder on the selected platform |
| `box status` / `box jobs` / `box logs` | balance and running jobs, recent jobs, a job's output |
| `box usage` / `box balance` / `box topup` | charges, balance changes, the top-up page |
| `box mcp` | run as a local MCP server over stdio for your agent |
| `box setup` | add box notes for agents to this repository (CLAUDE.md, AGENTS.md, skill files, Cursor rule) |

`box --help` and `box <command> --help` list every option. `--json` prints machine-readable output. Exit codes: 0 ok, 1 your build or tests failed, 2 bad usage or a local problem, 3 our side or your account.

## Pricing

Prepaid USD balance; only the time a build or test runs is charged, per started minute.

| | Per started minute |
|---|---|
| iOS (Xcode on a real Mac) | $0.05 |
| Android (emulator) | $0.02 |

Your first GitHub sign-in comes with $10. See `box status` for your balance and https://xenoci.com for the current prices.

## Issues

Report bugs and ask questions in [Issues](https://github.com/Xeno-CI/box-cli/issues). `box feedback "<note>"` sends a note with your last job attached. When a command fails, box sends a short error report (command, exit code, timings, version, OS, error code; no code, file contents, paths or environment values). Turn it off with `box telemetry off`, `BOX_TELEMETRY=0` or `DO_NOT_TRACK=1`.

By using box you agree to the [Terms](https://xenoci.com/terms) and [Privacy Policy](https://xenoci.com/privacy). box is made by IDEALAB.

---

Apple, Mac, macOS, iPhone, Xcode, Swift and SwiftUI are trademarks of Apple Inc., registered in the U.S. and other countries and regions. box is an independent service and is not affiliated with, sponsored or endorsed by Apple Inc.
