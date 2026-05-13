> SSOT: 프로젝트 도메인·스택·전역 룰

<!--
이 파일은 프로젝트 정체성·기술 스택·전역 제약의 권위 문서다.
다른 모든 문서는 여기를 참조(@CLAUDE.md)만 하고, 같은 사실을 복제하지 않는다.
agent들은 brief의 project_context로 이 파일 발췌를 받아 self-contained하게 동작한다.

AUTOFILL marker는 `/init-project` 실행 시 사용자 입력을 자동으로 채워 넣는 지점이다.
PM이나 사용자가 수동 편집해도 무방하지만, marker 자체(<!-- AUTOFILL:* -->)는 보존한다.
-->

## Project Identity
<!-- 한 줄로 "이 프로젝트는 무엇인가" 답하는 영역. 사용자/PM이 채움. -->
<!-- AUTOFILL:identity -->
- **Name**: <project-name>
- **One-liner**: <한 줄 정체성 — 누구를 위해, 무엇을, 왜>
<!-- /AUTOFILL:identity -->

## Domain
<!-- 비즈니스/문제 영역 컨텍스트. 도메인 용어집·핵심 개념. -->
<!-- AUTOFILL:domain -->
- **Domain**: <도메인 한 단어 — 예: e-commerce, devtools, healthcare>
- **Problem**: <해결할 핵심 문제>
- **Users**: <대상 사용자/페르소나>
- **Glossary** (필요 시):
  - <용어>: <정의>
<!-- /AUTOFILL:domain -->

## Stack
<!-- 언어·프레임워크·런타임·DB·핵심 라이브러리. Architect/Coder가 신뢰할 진리원천. -->
<!-- AUTOFILL:stack -->
- **Language**: <예: TypeScript / Python / Go>
- **Runtime / Framework**: <예: Node 20 + Next.js 15 / FastAPI / Gin>
- **Storage**: <예: PostgreSQL 16 / SQLite / 없음>
- **Key Libraries**: <예: Prisma, TanStack Query, Tailwind>
- **Package Manager**: <예: pnpm / uv / go mod>
<!-- /AUTOFILL:stack -->

## Constraints
<!-- 강제 제약·금기·비기능 요구. agent가 위반하면 안 되는 hard constraints. -->
<!-- AUTOFILL:constraints -->
- **Performance**: <예: 첫 응답 200ms 이하 / N/A>
- **Security/Privacy**: <예: PII 로그 금지 / 외부망 차단>
- **Compatibility**: <예: 브라우저 마지막 2버전 / Python 3.11+>
- **Forbidden**: <예: 외부 API 도입 금지, 새 의존성 추가 시 PM 승인>
<!-- /AUTOFILL:constraints -->

## UI Surface
<!--
UI 화면이 존재하는 프로젝트인지 PM이 판단하는 영역.
"yes"면 ux-designer agent가 활성화되어 wireframe/components/flows를 산출한다.
"no"면 ux-designer 비활성, Architect만으로 진행.
-->
<!-- AUTOFILL:ui_surface -->
- **Has UI**: <yes | no>
- **Surface Type** (yes일 때): <web | mobile | CLI-TUI | desktop>
- **Primary Screens** (high-level): <예: 로그인 / 대시보드 / 설정>
<!-- /AUTOFILL:ui_surface -->

## MVP Scope
<!--
"끝났다"고 부를 수 있는 최소 기능 집합. Architect가 backlog로 분해할 입력.
스코프 변경은 ⚡ Escalation 트리거다 (사용자 승인 필요).
-->
<!-- AUTOFILL:mvp -->
- **In Scope (MVP)**:
  - <기능 1>
  - <기능 2>
- **Out of Scope (defer)**:
  - <명시적으로 미루는 것>
- **Definition of Done**:
  - <검증 가능한 완료 기준>
<!-- /AUTOFILL:mvp -->

## Notes
<!-- 자유 메모. 사용자가 /init-project에 자유 텍스트로 던진 원본 시드가 보존된다. -->
<!-- AUTOFILL:notes -->
<원본 자유 텍스트 시드 / 추가 컨텍스트>
<!-- /AUTOFILL:notes -->

## Workflow Reference
<!--
SDLC harness 룰은 글로벌 PM 룰 파일이 SSOT.
프로젝트별 override가 필요할 때만 아래에 추가하고, 충돌 시 글로벌이 우선.
-->
- **PM 룰 (SSOT)**: @~/.claude/agents/_pm-rules.md
- **에스컬레이션 정책**: @~/.claude/agents/_pm-rules.md (Escalation 섹션)
- **Ledger (영속 메모리)**:
  - 영구 의사결정: `@.claude/ledger/decisions.md`
  - 현재 상태: `@.claude/ledger/current_state.md`
- **Workflow 산출물**:
  - 백로그: `.claude/workflow/backlog.md`
  - On-demand 상태: `.claude/workflow/status.md`
  - Brief 입력: `.claude/workflow/briefs/<task-id>.md`
  - Result 출력: `.claude/workflow/results/<task-id>.md`
