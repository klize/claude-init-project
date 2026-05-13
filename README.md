<!-- claude-init-project:v0.1 -->

# claude-init-project

> Multi-agent SDLC harness for Claude Code — 새 프로젝트마다 자동 주입.

빈 디렉토리에서 `claude` 켜고 `/init-project myapp` 한 줄이면 PM·Architect·UX·Coder·Tester·Reviewer 6역할 워크플로우, 게이트 3계층(◆ Gate / ⚡ Escalation / 📊 Status), 영속 ledger, 파일 기반 통신이 한꺼번에 깔린다. *어떤 머신에서든 똑같이.*

---

## What & Why

**무엇을 해결하나.** Claude Code 단독 세션은 강력하지만, 실전 프로젝트는 한 사람의 brain dump로 끝나지 않는다. 설계자(Architect)·구현자(Coder)·검증자(Tester/Reviewer) 역할 분리, "어떤 결정을 왜 했는가" 영구 기록, 사용자(=CEO)에게 *큰 결정만* 올라가는 escalation 룰이 필요하다. claude-init-project는 이 모두를 *재사용 가능한 harness*로 묶었다.

**왜 필요한가.** 매 프로젝트마다 같은 룰을 손으로 다시 깔지 않기 위해. 매 세션마다 컨텍스트 다 부어 토큰 태우지 않기 위해. 모델을 바꿔도(Claude ↔ Codex) 같은 인터페이스로 동작하기 위해. 그리고 *얇은 결정자* 원칙을 강제로 박아 PM이 추측·gold-plating·silent fail로 흐르지 않게 하기 위해.

**누구를 위한 건가.** Claude Code로 진지한 프로젝트(MVP 이상)를 굴리는 1인~소규모 팀. CLI/SDK·웹앱·모바일·내부 도구 등 SDLC 사이클이 있는 모든 산출물. spec → 설계 → 구현 → 검증 → 회고 사이클을 *agent 협업*으로 돌리고 싶은 사용자.

---

## Architecture

### v0.1 워크플로우 (요약 다이어그램)

```
USER  ◆ GATE 1  ⚡ ESC  📊 STATUS  ◆ GATE 2
 ▲      ▲        ▲       ▲          ▲
 └──────┴────────┴───────┴──────────┘
                  │
        ┌─────────┴──────────┐
        │  Main Claude (PM)  │
        │  • triage·라우팅   │
        │  • UI 표면 판단    │
        │  • 산출물 sync     │
        └─────────┬──────────┘
                  │
   ┌──────────────┼──────────────┐
   ▼              ▼              ▼
 Architect    UI/UX Designer    (없음)
 (Claude)     (Claude, cond.)
   │              │
 design.md    ux/wireframe.md
 backlog.md   ux/components.md
              ux/flows.md
   └──────┬───────┘
          ▼
   [Sync] PM이 두 산출물 정합성 검토 → backlog.md
          ▼
   [태스크 루프]
       Coder    (Claude or Codex)
       Tester   (Claude)
       Reviewer (Claude or Codex - second opinion)
          │
          ▼  이슈 → PM triage
          │   • 코드 결함  → Coder
          │   • 설계 결함  → Architect
          │   • 외부 블로커 → ⚡ User
          ▼
   [통합 검증] → USER 보고 (◆ GATE 2)
```

### 5역할 + PM (한 줄 요약)

| 역할 | 책임 | 주요 산출물 | 백엔드 (1순위 / Codex) |
|---|---|---|---|
| **PM (Main Claude)** | 라우팅·triage·escalation·UI 표면 판단·산출물 sync·ledger 갱신 | brief / 분류 결정 | Claude |
| **Architect** | 시스템·데이터·API 설계, 태스크 분해 | `design.md`, `backlog.md` | Claude / — |
| **UI/UX Designer** | 화면·플로우·컴포넌트 (UI 표면 있을 때만) | `ux/{wireframe,components,flows}.md` | Claude / — |
| **Coder** | 단일 태스크 surgical 구현 (Karpathy 4원칙 베이스) | `src/**`, `results/<id>.md` | Claude / Codex |
| **Tester** | 자동 테스트 작성·실행·통합 검증 | test files, `results/<id>.md` | Claude / Codex (자동만) |
| **Reviewer** | 코드 리뷰 — 행동 결함·edge case·integration risk | `results/<id>.md` | Claude / Codex (second opinion) |

자세한 매핑·Codex 호출 패턴은 [`docs/v0.1-spec.md`](docs/v0.1-spec.md) §3·§10, [`docs/codex-bridge.md`](docs/codex-bridge.md) 참조.

---

## Quick Start

```bash
# 1. 설치 (한 번만)
git clone https://github.com/klize/claude-init-project ~/claude-init
cd ~/claude-init && ./install.sh

# 2. 사용 — 빈 폴더에서
mkdir myapp && cd myapp && claude
> /init-project myapp
> B2B SaaS for inventory. Stack: Next.js + Supabase.
> Users: 한국 소상공인. MVP: 바코드 스캔.
```

`/init-project` 한 번이면 `CLAUDE.md` + `.claude/{ledger,workflow}/` 시드, ADR-001 자동 기록, ◆ GATE 1(spec 합의) 진입까지 자동.

빈 디렉토리에서 `claude` 켜기만 해도 SessionStart hook이 `/init-project` 사용법을 안내한다 ([`hooks/settings-snippet.json`](hooks/settings-snippet.json)).

---

## Installation

### macOS / Linux (bash)

```bash
git clone https://github.com/klize/claude-init-project ~/claude-init
cd ~/claude-init

./install.sh                # copy mode (기본, 권장)
./install.sh --link         # 심볼릭 링크 모드 (저장소 수정이 ~/.claude에 즉시 반영)
./install.sh --dry-run      # 실제 적용 없이 무엇을 할지만 출력
```

### Windows PowerShell

```powershell
git clone https://github.com/klize/claude-init-project $HOME\claude-init
cd $HOME\claude-init

.\install.ps1               # copy mode (기본)
.\install.ps1 -Link         # 심볼릭 링크 모드 (Developer Mode 또는 관리자 권한 필요)
.\install.ps1 -DryRun       # 미리보기
```

### 원라이너 (저장소 클론 없이)

```bash
# Unix
curl -fsSL https://raw.githubusercontent.com/klize/claude-init-project/main/install.sh | bash

# Windows PS
irm https://raw.githubusercontent.com/klize/claude-init-project/main/install.ps1 | iex
```

원라이너는 내부에서 임시 위치에 clone 후 `./install.sh`(또는 `.\install.ps1`)를 호출한다.

### `--copy` vs `--link`

| 모드 | 장점 | 단점 |
|---|---|---|
| `--copy` (기본) | 저장소 지워도 `~/.claude/` 안전. 가장 단순. | 저장소 업데이트 후 다시 `install` 필요. |
| `--link` | 저장소 `git pull` → 즉시 반영. 개발·편집 편함. | 저장소 디렉토리 옮기면 깨짐. Windows는 권한 필요. |

기본은 `--copy`. 본 저장소를 *직접 수정*하며 쓰는 컨트리뷰터만 `--link` 권장.

설치 시 자동으로 수행되는 것:
- `~/.claude/agents/<role>.md` (5역할 + `_pm-rules.md`)
- `~/.claude/commands/init-project.md`
- `~/.claude/templates/{brief.md, result.md, project-skeleton/}`
- `~/.claude/settings.json`의 `hooks.SessionStart`에 우리 hook 머지 (jq 또는 ConvertFrom-Json 사용)

머지 전 `~/.claude/settings.json`은 자동 백업(`.bak.<timestamp>`).

---

## Anatomy

### 설치 후 사용자 머신

```
~/.claude/
├── agents/                 # 글로벌 에이전트 정의 (모든 프로젝트 자동 노출)
│   ├── _pm-rules.md        #   PM 운영 룰
│   ├── architect.md        #   설계 에이전트
│   ├── ux-designer.md      #   UI/UX 에이전트
│   ├── coder.md            #   구현 (Karpathy 4원칙 베이스)
│   ├── tester.md           #   테스트
│   └── reviewer.md         #   리뷰
├── commands/
│   └── init-project.md     # /init-project 슬래시 커맨드
├── templates/
│   ├── brief.md            # brief 표준 스키마
│   ├── result.md           # result 표준 스키마 (강제 7필드)
│   └── project-skeleton/   # /init-project 시 복사되는 시드
│       ├── CLAUDE.md
│       └── .claude/{ledger/, workflow/}
└── settings.json           # SessionStart hook 머지된 사용자 설정
```

### 새 프로젝트 ( `/init-project myapp` 후 )

```
myapp/
├── CLAUDE.md               # 프로젝트 정체성·도메인·스택·룰 (SSOT)
└── .claude/
    ├── ledger/
    │   ├── decisions.md    # 영구 의사결정 (ADR)
    │   └── current_state.md# 한 페이지 현재 상태
    └── workflow/
        ├── backlog.md      # task 분해
        ├── status.md       # on-demand 사용자 view
        ├── briefs/         # PM이 작성한 task 명세
        ├── results/        # agent가 작성한 결과 (강제 7필드)
        ├── tasks/          # 부가 작업 메모
        └── escalations/    # ⚡ 사용자 결정 영구 기록
```

---

## Workflow

세 가지 게이트만 기억하면 된다 (자세한 룰은 [`docs/escalation.md`](docs/escalation.md)):

- **◆ Fixed Gates** — 프로젝트당 2번 (시작=spec 승인, 끝=완료 보고). 사용자가 반드시 마주침.
- **⚡ Escalation** — PM이 자동 트리거. 트리거: 스코프 변경 / 큰 trade-off (≥4시간 되돌리기) / 외부 블로커 / 반복 실패 / PM 인지 한계.
- **📊 On-demand Status** — 사용자가 "어떻게 돼가?" 물으면 한 페이지 요약. 평소엔 침묵.

**SSOT 원칙** ([`docs/ssot.md`](docs/ssot.md)): 같은 사실은 한 파일에만. CLAUDE.md = 프로젝트 정체성, decisions.md = 영구 결정, current_state.md = 현재 상태. 다른 곳에선 link만.

**file-based 통신**: agent들은 in-memory가 아닌 `briefs/<id>.md` → `results/<id>.md` 파일로 주고받는다. 컨텍스트 절약 + 모델 무관 + git 회고 가능.

---

## Customization

**프로젝트별 override**: 글로벌 정의를 비활성하려면 프로젝트 루트에 같은 경로로 파일을 두면 된다.

```
myapp/.claude/agents/coder.md   # ← 이 파일이 있으면 ~/.claude/agents/coder.md는 비활성
```

용도 예: 특정 프로젝트만 Coder 룰을 바꾸고 싶을 때 (예: TDD 강제 추가, 특정 lint 룰 강제 등).

**룰 자체 수정**: `~/.claude/agents/<role>.md`를 직접 편집하면 모든 프로젝트에 반영. 단 *글로벌 변경은 신중히* — 기존 프로젝트의 ledger와 일관성 깨질 수 있음.

---

## Multi-model (Codex)

Coder·Reviewer는 Codex 백엔드로 swap 가능. 호출 패턴은 표준 `codex exec` 한 줄:

```bash
{ project_context + role_rules + brief } | codex exec --skip-git-repo-check > results/T-001.md
```

자인 제약(stateless·`~/.claude/` 자동 로드 X·sandbox)·표준 호출 예시·옵션 가이드는 [`docs/codex-bridge.md`](docs/codex-bridge.md). PM은 task 시작 전 `_pm-rules.md` §1.3 휴리스틱으로 backend 자동 결정.

---

## Documentation

| 파일 | 한 줄 설명 |
|---|---|
| [`docs/v0.1-spec.md`](docs/v0.1-spec.md) | 워크플로우·역할·통신·게이트·디렉토리의 권위자 (SSOT) |
| [`docs/ssot.md`](docs/ssot.md) | "같은 사실 두 곳 금지" 룰 + 권위자 매트릭스 |
| [`docs/escalation.md`](docs/escalation.md) | ⚡ Escalation 트리거의 *관찰 가능* 신호 카탈로그 |
| [`docs/schemas.md`](docs/schemas.md) | brief / result 필드 정의 + self-contained 원칙 |
| [`docs/codex-bridge.md`](docs/codex-bridge.md) | Codex backend 호출 표준 패턴·옵션·안티패턴 |
| [`docs/install-notes.md`](docs/install-notes.md) | SessionStart hook 머지·검증·비활성화 가이드 |

---

## Status / Roadmap

- **현재**: v0.1 staging — 6역할 정의, /init-project 커맨드, hook, 템플릿, 설치 스크립트 완성. 단일 사용자 데일리 사용 가능 단계.
- **확장 가능 영역** (필요 시 활성):
  - `.claude/ledger/interfaces.md` — API 컨슈머 ≥ 2 도달 시 신설
  - `.claude/ledger/known_failures.md` — 동일 실패 패턴 ≥ 2회 시 신설
  - GitHub Actions integration (CI에서 reviewer 자동 호출 등)
  - 다중 컨트리뷰터 시 ledger merge 정책 정형화

---

## License / Credits

- **Karpathy CLAUDE.md** — Coder의 4원칙 (Think Before Coding / Simplicity First / Surgical Changes / Goal-Driven Execution) 베이스. 멀티에이전트 환경에 맞게 보강.
- **Codex consultation** — Codex 자인·multi-model swap 패턴 검증.
- **Anthropic Claude Code** — agent / hook / slash command 인프라.

License: [MIT](LICENSE).
