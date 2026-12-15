# @xenoci/box

코딩 에이전트용 box CLI 와 MCP 서버입니다. 윈도우, 리눅스, 맥 어디서나 iOS 와 macOS 앱을 빌드하고, 테스트하고, 스크린샷을 찍고, 화면을 조작합니다. iOS 작업은 실제 맥의 Xcode 에서 실행됩니다. 손님 컴퓨터에 맥이나 Xcode, 시뮬레이터가 없어도 됩니다.

문서: https://docs.xenobox.dev · 설치 안내: https://xenobox.dev/setup

## 설치

`box` 를 PATH 에 두려면 sudo 없이 사용자 폴더에 설치합니다. 바이너리는 `~/.local/bin/box` 에 놓입니다.

```bash
npm install -g --prefix ~/.local @xenoci/box
```

한 번만 실행하려면 `npx -y @xenoci/box <명령>` 을 씁니다. 이 패키지는 윈도우, 리눅스, 맥(x64 와 arm64)용 box 바이너리와 SHA256SUMS 를 그대로 담고 있어 추가로 받는 파일도, 설치 스크립트도 없습니다. 패키지 버전이 box 버전입니다. 업데이트는 같은 설치 명령에 `@latest` 를 붙여 합니다.

`latest` 태그는 운영에 올라간 판이고, 그 다음 판은 `next` 태그로 먼저 나갑니다. 문서의 설치 명령은 `@latest` 를 받습니다.

## 로그인

`box login` 은 브라우저로 GitHub OAuth 로그인을 엽니다. 브라우저가 없는 머신에서는 명령이 출력하는 장치 코드를 https://github.com/login/device 에 입력합니다. 로그인은 사용자마다 하며, 토큰은 그 사용자의 설정 폴더에만 저장됩니다.

```bash
box login
box login --status
```

## 주요 명령

```bash
box build            # 프로젝트를 실제 맥의 Xcode 로 빌드
box test             # 테스트를 실행하고 실패를 파일:줄 로 돌려받음
box screenshot       # 시뮬레이터 화면을 찍어 돌려받음
box run              # 앱을 띄운 채 유지
box exec -- <명령>   # 맥에서 명령을 실행
box mcp              # MCP 서버로 실행 (stdio)
```

Claude Code 나 Codex 에서 MCP 로 붙일 때:

```json
{ "mcpServers": { "box": { "command": "npx", "args": ["-y", "@xenoci/box", "mcp"] } } }
```

## 문서

- 문서 전체: https://docs.xenobox.dev
- 설치와 첫 빌드: https://xenobox.dev/setup
- 이 패키지의 소스: https://github.com/xenobox-dev/box-cli

Apple, Mac, macOS, iPhone, Xcode 는 미국 및 다른 국가에 등록된 Apple Inc. 의 상표입니다. box 는 독립 서비스이며 Apple Inc. 와 제휴, 후원, 보증 관계가 없습니다.
