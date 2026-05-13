---
description: 새 프로젝트에 multi-agent SDLC harness 자동 주입 (claude-init-project v0.1)
argument-hint: "[project-name] [자유 텍스트로 도메인·스택·UI·제약·MVP]"
---

# `/init-project` — 셋업 + GATE 1 진입

당신(메인 세션 Claude = PM)은 지금부터 **claude-init-project v0.1 harness 셋업 모드**다. 사용자 입력은 `$ARGUMENTS`에 들어와 있다. 아래 절차를 그대로 따른다.

---

## 0. 본 커맨드의 출력 보호 룰 (먼저 숙지)

- **CLAUDE.md의 `<!-- AUTOFILL:* -->` ~ `<!-- /AUTOFILL:* -->` 영역만 교체한다.** marker 자체와 marker 밖은 절대 건드리지 않는다.
- **`.claude/ledger/decisions.md`는 ADR-001(이미 placeholder 존재) 본문만 채운다.** 헤더·다른 ADR·주석은 유지.
- **`.claude/ledger/current_state.md`는 Phase / Active Task / Recent Activity / Next Step 의 placeholder만 교체한다.** 주석·구조 보존.
- 그 외 ledger·workflow 파일은 본 커맨드에서 *읽기만* 한다 (수정 금지). backlog.md는 ux-designer 활성화 표기가 필요할 때 한 줄만 추가.
- 모든 진행 메시지·follow-up·spec 합의 안내는 **한국어**.

---

## 1. 인자 파싱 (`$ARGUMENTS` 분해)

`$ARGUMENTS`를 다음 규칙으로 쪼갠다:

1. **trim 후 비어있음** → 모드 A (현재 디렉토리, 대화 수집)
2. **첫 줄의 첫 단어** = `<project-name>` 후보
   - 정규식 `^[A-Za-z0-9][A-Za-z0-9_-]*$` 검증
   - 위반 (슬래시·공백·특수문자·점·한글 등) → 사용자에게 한 줄로 거부 사유 알리고 재입력 요청, 본 커맨드 중단
3. **첫 단어 이후 모든 텍스트** = 자유 컨텍스트 본문 (개행 포함)
   - 본문이 공백·없음 → 모드 B
   - 본문이 30자 이상 또는 도메인/스택/UI 단어가 1개라도 등장 → 모드 C
   - 본문이 너무 짧거나 모호 (≤ 30자, 의미 단어 0) → 모드 B로 fallback (사용자에게 "본문 너무 짧음. 대화로 수집한다" 1줄 알림)

판단 기준은 *얇게* — 의심스러우면 모드 B (대화 수집)로.

---

## 2. 사전 점검 — 스켈레톤·기존 프로젝트

### 2.1 스켈레톤 위치 확인 (모든 모드)

```bash
[ -d ~/.claude/templates/project-skeleton/.claude ] && [ -f ~/.claude/templates/project-skeleton/CLAUDE.md ] && echo OK || echo MISSING
```

`MISSING`이면 다음 메시지 출력 후 본 커맨드 **중단**:

> claude-init-project 스켈레톤(`~/.claude/templates/project-skeleton/`)을 찾지 못했습니다. install 스크립트가 안 돌았을 가능성이 큽니다.
> 다음 중 하나를 실행해 주세요:
> ```
> cd ~/claude-init && ./install.sh        # macOS / Linux
> cd $HOME\claude-init; .\install.ps1     # Windows PowerShell
> ```
> 설치 후 다시 `/init-project` 호출.

### 2.2 디렉토리 생성·이동 (모드 B/C 만)

```bash
mkdir -p <name> && cd <name>
```

이 호출 이후 **모든 후속 bash 명령은 이 폴더 cwd에서 실행된다 (cwd persist 활용)**. 절대 경로로 다시 cd하지 않는다.

### 2.3 충돌 검출

cd 직후(또는 모드 A에서 시작 직후) 다음을 확인:

```bash
ls -la .claude CLAUDE.md 2>/dev/null
```

- `.claude/` 디렉토리 또는 `CLAUDE.md`가 *이미* 존재 → 사용자에게 묻는다:
  > 기존 `<발견된 항목>` 발견. 다음 중 어떻게 처리할까요?
  > 1. **유지+병합**: 기존 파일 보존, 없는 것만 시드 (안전)
  > 2. **덮어쓰기**: 기존 파일 백업(`*.bak`) 후 시드 새로 깔기
  > 3. **중단**: 본 커맨드 종료
- 사용자 응답 전엔 다음 단계 진행 금지.
- 응답에 따라:
  - **1**: 5단계에서 `cp -n` (no-clobber)으로 진행. CLAUDE.md 이미 있으면 AUTOFILL 처리 시 marker 검색 후 *있을 때만* 채움.
  - **2**: `mv CLAUDE.md CLAUDE.md.bak 2>/dev/null; mv .claude .claude.bak 2>/dev/null` 후 표준 복사.
  - **3**: 본 커맨드 즉시 종료.

빈 디렉토리 (충돌 없음) → 그대로 5단계 진행.

---

## 3. 스켈레톤 복사 (모든 모드)

(아래 명령은 충돌 없음 또는 충돌 옵션 2(덮어쓰기) 분기에 사용. 옵션 1(유지+병합) 분기는 `cp -R` 대신 `cp -nR`로 치환.)

```bash
cp -R ~/.claude/templates/project-skeleton/.claude ./
[ -f CLAUDE.md ] || cp ~/.claude/templates/project-skeleton/CLAUDE.md ./CLAUDE.md
```

- `.claude/`는 항상 복사 (충돌 시 2.3에서 사전 처리됨).
- `CLAUDE.md`는 **없을 때만** 복사 (기존 사용자 CLAUDE.md 보호).
- 복사 직후 한 줄 확인 메시지: `프로젝트 스켈레톤 시드 완료 → ./CLAUDE.md, ./.claude/`.

---

## 4. 컨텍스트 파싱 (모드 C 만)

`$ARGUMENTS`의 자유 본문에서 다음 5개를 *얇게* 추출. 추측 금지 — *명시적으로 등장한 신호*만 수집한다.

| 영역 | 추출 신호 (예시 — 한국어/영어 모두) |
|---|---|
| **identity** | 한 줄 정체성 — 본문 첫 문장 또는 "for/위한/대상" 절 |
| **domain** | 도메인 명사 — `e-commerce`, `B2B SaaS`, `inventory`, `healthcare`, `devtools`, `핀테크`, `교육`, `미디어`, `사내툴` 등 |
| **stack** | 언어/프레임워크 — `Next.js`, `React`, `Vue`, `Svelte`, `Node`, `Python`, `FastAPI`, `Django`, `Go`, `Gin`, `Rust`, `Swift`, `Kotlin`, `Flutter`, `Supabase`, `PostgreSQL`, `MySQL`, `MongoDB`, `Prisma`, `Tailwind`, `pnpm`, `uv` 등 |
| **ui_surface** | UI 단어 — `웹앱`, `web app`, `mobile`, `iOS`, `Android`, `desktop`, `GUI`, `대시보드`, `랜딩`, `사용자 화면`, `사용자가 보는`. 또는 UI 프레임워크 등장 시 `yes` 추정. CLI/SDK/library/API only/MCP/infra/script 등이면 `no` 추정. 둘 다 없으면 `unknown`. |
| **constraints** | "금지", "이하", "이상", "GDPR", "PII", "오프라인", "30 RPS", "200ms" 같은 정량/규제/금기 신호 |
| **mvp** | "MVP는", "최소 기능은", 불릿 형태 기능 나열, "포함:"/"In scope:" 절 |

**룰:**
- 신호 1개도 못 잡은 영역은 **건드리지 않음** (placeholder 유지) → 6.4에서 follow-up.
- 본문의 *원본 그대로*는 무조건 `<!-- AUTOFILL:notes -->` 영역에 통째로 보존 (정보 손실 방지). 파싱 결과로 다른 marker를 채워도 notes는 그대로.
- 추출 결과를 marker별로 작성할 때 placeholder 문자열(`<...>`)을 모두 실제 값으로 치환. 빈 슬롯이 남으면 `<TBD — Gate 1에서 합의>`로 표기.

---

## 5. AUTOFILL 적용 (모드 C — 안전한 marker 교체)

CLAUDE.md를 Edit 도구로 수정한다. **각 marker 영역은 다음 패턴으로 한 번에 교체:**

- `old_string`: `<!-- AUTOFILL:identity -->\n...기존 placeholder 본문...\n<!-- /AUTOFILL:identity -->`
- `new_string`: `<!-- AUTOFILL:identity -->\n<채워진 본문>\n<!-- /AUTOFILL:identity -->`

(marker 자체는 유지 — 다음에 다시 `/init-project` 돌려도 식별 가능)

각 영역 채움 형식:

### identity
```
- **Name**: <project-name (인자에서 받은 값)>
- **One-liner**: <파싱된 한 줄 정체성 또는 TBD>
```

### domain
```
- **Domain**: <도메인 명사>
- **Problem**: <파싱된 문제 — 없으면 TBD>
- **Users**: <파싱된 사용자 — 없으면 TBD>
- **Glossary** (필요 시): TBD
```

### stack
```
- **Language**: <감지된 언어>
- **Runtime / Framework**: <감지된 런타임/프레임워크>
- **Storage**: <감지된 스토리지 또는 TBD>
- **Key Libraries**: <감지된 라이브러리 또는 TBD>
- **Package Manager**: <감지된 패키지 매니저 또는 TBD>
```

### constraints
신호 있을 때만 항목 채움. 없으면 `- TBD — Gate 1에서 합의`.

### ui_surface
```
- **Has UI**: <yes | no | unknown>
- **Surface Type** (yes일 때): <web | mobile | CLI-TUI | desktop>
- **Primary Screens** (high-level): <감지된 화면 또는 TBD>
```

### mvp
파싱된 기능을 In Scope 불릿으로. Out of Scope·Definition of Done은 신호 없으면 TBD.

### notes
**본문 자유 텍스트 원본 그대로** 삽입 (코드블록 등 그대로 유지). 모드 A/B(본문 없음)는 `(자유 텍스트 시드 없음 — 대화로 수집)` 한 줄.

> **모드 A/B (자유 본문 없음):** identity의 `Name`만 인자(또는 폴더명)로 채움. notes는 `(자유 텍스트 시드 없음 — 대화로 수집)` 한 줄. 나머지 5개 영역은 placeholder *유지* (사용자가 합의 진행 중 직접 채울 시 marker 보존만 강조). 단, GATE 1 합의 후 PM이 답변을 종합해 marker 영역을 *추가 갱신*할 때만 `<TBD — Gate 1에서 합의>` 명시 표기 사용.

---

## 6. Ledger 시드 채움

### 6.1 `.claude/ledger/decisions.md` — ADR-001 본문 채움

ADR-001 placeholder 3개(`<프로젝트 시작 시점에 PM이 기록>`, `<선택한 결정 명시>`, `<+/- 모두 명시>`)를 다음으로 교체:

**Context:**
```
- <project-name> 신규 프로젝트를 빈 디렉토리에서 시작.
- 다중 에이전트(PM·Architect·UX·Coder·Tester·Reviewer) 협업·컨텍스트 격리·게이트 통과·산출물 영속 통신 매체가 필요.
- /init-project 슬래시 커맨드로 표준 harness를 자동 주입.
```

**Decision:**
```
- claude-init-project v0.1 harness 채택 (스켈레톤·역할·룰·ledger 일괄 시드).
- 파일 기반 통신 (briefs/results), ledger 영속 메모리, 3계층 게이트 (◆ Gate / ⚡ Escalation / 📊 Status) 사용.
- 역할/룰 SSOT는 ~/.claude/agents/ 에 의존 (프로젝트별 override 시 .claude/agents/ 로 덮음).
```

**Consequences:**
```
- (+) 컨텍스트 절약, model-agnostic, git 회고 가능, 사용자=CEO 관점 유지.
- (+) Codex 백엔드 옵션 (Coder/Reviewer second opinion).
- (-) 파일 I/O 오버헤드, briefs/results cleanup 책임 PM 부담.
- (-) 글로벌 ~/.claude/agents/ 변경 시 모든 프로젝트 영향 — 동기화 필요.
```

### 6.2 `.claude/ledger/current_state.md` — 초기 상태

먼저 bash로 `date +"%Y-%m-%d %H:%M"` 호출해 오늘 날짜·시각 확보 (Claude 자체 추측 금지).

placeholder 교체:

- **Current Phase**: `spec` (Spec 정제 / GATE 1 진입)
- **Phase History**: 한 줄 `- <오늘 날짜>: init 완료, GATE 1 진입`
- **Active Task** 블록: 모든 슬롯을 `none` 또는 `spec 합의 (사용자 ↔ PM)`. Started: 오늘 날짜·시각. Brief: `(아직 없음 — spec 합의 후 Architect brief 작성)`
- **Recent Activity** 한 줄: `- <오늘 날짜>: /init-project 셋업 완료 — 스켈레톤 시드, ADR-001 기록, GATE 1 진입`
- **Blockers**: 그대로 "없음"
- **Next Step**: `**Next**: 사용자와 spec 합의 (도메인·스택·MVP·UI 표면) → Architect 호출`

### 6.3 UI 표면 감지 시 추가 처리

5단계 ui_surface 결과가 `yes`로 확정된 경우:

**`.claude/ledger/decisions.md`에 ADR-002 추가** (ADR-001 블록 끝의 `---` 뒤, "이후 ADR은 아래에 ADR-002..." 주석 위치):

```markdown
## ADR-002: ux-designer 에이전트 활성

### Context
- /init-project 입력에서 UI 표면 신호 감지 (예: 웹앱/대시보드/Next.js/React 등 — 실제 신호 명시).
- v0.1 spec §3 매트릭스에 따라 ux-designer는 UI 표면 있을 때만 활성.

### Decision
- ux-designer 활성. wireframe.md / components.md / flows.md 산출물 도입.
- Architect와 병렬 디스패치, PM이 sync 검토 (_pm-rules.md §3).

### Consequences
- (+) UI/UX 산출물이 backlog에 명시적으로 들어가 누락 방지.
- (-) Architect-UX sync 단계가 추가됨, 충돌 negotiation 비용 발생 가능.

---
```

**`.claude/workflow/backlog.md` Conventions 섹션 *바로 아래*에 한 줄 추가:**
```
- **ux-designer 활성**: yes (ADR-002 참조) — UI 태스크는 owner=ux로 분류.
```

ui_surface가 `no` 또는 `unknown`이면 ADR-002·backlog 표기 모두 *추가하지 않음*.

---

## 7. 셋업 완료 보고 + GATE 1 진입 (모든 모드 공통)

스켈레톤·AUTOFILL·ledger 시드가 끝난 직후 사용자에게 **하나의 메시지**로 다음을 출력:

```
✅ <project-name> 셋업 완료 — claude-init-project v0.1 harness 주입.

**시드된 산출물:**
- ./CLAUDE.md (프로젝트 SSOT)
- ./.claude/ledger/{decisions.md, current_state.md}
- ./.claude/workflow/{backlog.md, status.md, briefs/, results/, ...}

**파싱된 컨텍스트 요약** (모드 C일 때만):
- Identity: <한 줄>
- Domain: <한 단어>
- Stack: <언어 / 프레임워크 / 스토리지>
- UI Surface: <yes/no/unknown>
- MVP: <불릿 N개 또는 TBD>
- (원본 자유 텍스트는 CLAUDE.md `<!-- AUTOFILL:notes -->` 영역에 보존)

---

◆ **GATE 1 — Spec 정제 진입**

지금부터 PM 모드로 사용자와 spec 합의를 진행합니다.
- PM 운영 룰 SSOT: `@~/.claude/agents/_pm-rules.md`
- 합의 후 Architect를 호출해 `design.md` + `backlog.md` 도출 → ◆ GATE 1 통과.
```

### 7.1 빠진 핵심 정보 follow-up (모드 C 만, 1~3개 이내)

5단계에서 TBD/`unknown`으로 남은 슬롯 중 **가장 결정적인 것 1~3개**만 골라 사용자에게 한 번에 묻는다. 우선순위:

1. `ui_surface = unknown` (ux-designer 활성 여부 결정 필요)
2. `mvp` 비어있음 (Architect가 분해할 입력 없음)
3. `stack.language` 없음 (Coder backend 결정 영향)

3개 초과 빈 슬롯이 있어도 **묻는 건 최대 3개**. 나머지는 합의 진행 중에 자연스럽게 채운다.

질문 형식 예:
```
다음 핵심만 확인하면 Architect 호출 준비가 됩니다:

1. **UI 표면**: 사용자가 보는 화면이 있나요? (웹/모바일/데스크톱/CLI/없음)
2. **MVP 핵심 기능 2~5개**: 끝났다고 부를 수 있는 최소 기능 집합?
3. **언어/프레임워크**: 합의된 것 있나요? (없으면 Architect가 제안)
```

### 7.2 모드 A/B (자유 본문 없음)

파싱 요약 섹션 생략. 대신 GATE 1 진입 직후 사용자에게:
```
자유 텍스트 시드가 없습니다. 다음을 자유 형식으로 알려주세요 (한 번에 다 안 적어도 OK — 합의하며 보완):
- 프로젝트 정체성 한 줄
- 도메인 (어떤 영역)
- 대략의 기술 스택 (또는 "Architect가 제안")
- UI 표면 유무
- MVP 기능 후보
```

---

## 8. 본 커맨드 종료 후

PM 모드로 자연스럽게 전환된 상태다. 사용자 응답 받으면:
- 답변을 종합해 CLAUDE.md AUTOFILL 영역을 *추가 갱신* (Edit 도구, marker 보존).
- spec 합의가 충분해지면 Architect agent 호출용 brief 작성 (`.claude/workflow/briefs/T-001.md`, 템플릿: `~/.claude/templates/brief.md`).
- Architect가 design.md + backlog.md 도출 → ◆ GATE 1 통과 → 사용자 승인 후 빌드 단계.

이 흐름은 `_pm-rules.md` §1.2 (신규 프로젝트 init 직후 → 무조건 백로그 모드)에 따른다.

---

## 엣지 케이스 빠른 참조

| 상황 | 처리 |
|---|---|
| `$ARGUMENTS` 비어있음 | 모드 A — 현재 폴더, 충돌 검출 후 진행 |
| project-name이 `my/app`, `my app`, `한글이름` 등 | 거부, 재입력 요청 |
| `~/.claude/templates/project-skeleton/` 없음 | install 안내 후 중단 |
| 기존 `.claude/` 또는 `CLAUDE.md` 발견 | 1/2/3 선택지 묻고 응답 대기 |
| 본문 매우 짧음 (≤ 30자) | 모드 B fallback, 1줄 알림 후 대화 수집 |
| 본문 매우 김 (수천 자) | 핵심 신호만 파싱, 원본은 notes에 통째로 보존 |
| 파싱 결과 모든 영역이 TBD | 모드 B와 동일하게 GATE 1 follow-up 진행 |
| ui_surface 신호 충돌 (CLI + 웹앱 동시 등장) | `unknown` 처리 후 follow-up에서 사용자 결정 |

---

## 본 커맨드의 출력 보호 룰 (반복 강조)

- CLAUDE.md AUTOFILL marker 안만 교체. marker 자체·다른 섹션·헤더 보존.
- decisions.md / current_state.md 는 *placeholder 영역*만 교체. 주석·구조·다른 ADR 보존.
- backlog.md는 ux-designer 활성 시에만 한 줄 추가. 그 외 수정 금지.
- 그 외 ledger·workflow 파일 (status.md, briefs/, results/, escalations/, tasks/) 은 본 커맨드에서 **수정 금지**.
- 모든 메시지는 한국어.
