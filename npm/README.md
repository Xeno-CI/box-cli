# @xenoci/box

The box CLI and MCP server for coding agents: build, test, screenshot and drive iOS and Android apps from Linux, WSL or macOS. iOS jobs run in Xcode on a real Mac.

```json
{ "mcpServers": { "box": { "command": "npx", "args": ["-y", "@xenoci/box", "mcp"] } } }
```

`npx -y @xenoci/box <command>` runs any box command. On first use this package downloads the box binary for your OS and CPU from https://xenoci.com/download/, checks it against the published SHA256SUMS and keeps it in `~/.cache/box/bin/`. Sign in with the MCP `login` tool, `npx -y @xenoci/box login`, or the `BOX_API_KEY` environment variable.

Docs and source of this package: https://github.com/Xeno-CI/box-cli · Setup: https://xenoci.com/setup

Apple, Mac, macOS, iPhone and Xcode are trademarks of Apple Inc., registered in the U.S. and other countries and regions. box is an independent service and is not affiliated with, sponsored or endorsed by Apple Inc.
