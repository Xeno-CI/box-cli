# @xenoci/box

The box CLI and MCP server for coding agents: build, test, screenshot and drive iOS and Android apps from Windows, Linux or macOS. iOS jobs run in Xcode on a real Mac.

```json
{ "mcpServers": { "box": { "command": "npx", "args": ["-y", "@xenoci/box", "mcp"] } } }
```

`npx -y @xenoci/box <command>` runs any box command; to keep `box` on your PATH without `sudo`, run `npm install -g --prefix ~/.local @xenoci/box` (it lands in `~/.local/bin/box`). The package carries the box binaries for Windows, Linux and macOS (x64 and arm64) with their SHA256SUMS, so nothing else is downloaded and no install script runs; the package version is the box version. Update with the same `npm install` line and `@latest`.

Docs and source of this package: https://github.com/Xeno-CI/box-cli · Setup: https://docs.xenoci.com/setup

Apple, Mac, macOS, iPhone and Xcode are trademarks of Apple Inc., registered in the U.S. and other countries and regions. box is an independent service and is not affiliated with, sponsored or endorsed by Apple Inc.
