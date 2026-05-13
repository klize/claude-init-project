# brief / result 스키마 명세

> SSOT: brief/result 필드 정의의 권위자.
> 템플릿 자체는 `~/.claude/templates/{brief,result}.md` (사용자 머신 기준).
> 워크플로우 전체 컨텍스트는 `~/workspace/claude-init-project/docs/v0.1-spec.md` §4·§5 참조.

---

## 1. 왜 표준 스키마인가

**목적**: PM ↔ agent 통신을 *file-based*로 끊고도 동작하게 하는 인터페이스 계약.
- 모델 무관 (Claude subagent든 `codex exec`든 동일 입출력)
- 영속성 (git에 들어가 회고 가능)
- 컨텍스트 격리 (agent 간 in-memory leak 없음)
- PM 토큰 절약 (PM이 agent 출력 통째로 안 받고 result.md만 읽음)

**강제 룰**: brief는 PM만 작성, result는 agent만 작성. 양쪽 모두 필드 누락 시 워크플로우 깨짐.

---

## 2. brief.md 스키마

frontmatter 3필드 + 본문 8섹션.

### 2.1 frontmatter

| 필드 | 필수 | 값 | 설명 |
|---|---|---|---|
| `task_id` | ✅ | `T-NNN` | 프로젝트 내 unique. `backlog.md` 항목과 매칭. |
| `agent` | ✅ | `architect` \| `ux-designer` \| `coder` \| `tester` \| `reviewer` | 호출할 역할. |
| `backend` | ✅ | `claude` \| `codex` | 실제 실행 백엔드. Codex일 때 `project_context` 더 두텁게. |

### 2.2 본문 필드

#### `goal` (필수, 한 줄)
**의미**: 이 task가 무엇을 달성하는지 한 문장.
- 좋은 예: `사용자 로그인 시 JWT 토큰을 발급하고 쿠키에 set한다.`
- 잘못된 예: `로그인 개선` (무엇을 어떻게 개선하는지 verifiable하지 않음)

#### `acceptance_criteria` (필수, 체크리스트)
**의미**: 완료 판정 기준. 각 항목은 *관찰 가능한 신호*로 표현.
- 좋은 예:
  - `[ ] POST /login에 valid credential 시 200 + Set-Cookie: jwt=...`
  - `[ ] invalid credential 시 401`
  - `[ ] tests/auth/login.test.ts 전부 pass`
- 잘못된 예: `[ ] 로그인이 잘 동작한다` (판정 불가)

**왜 강제인가**: 코더의 *Goal-Driven Execution* (Karpathy 4원칙) 의 verifiable goal 그 자체.

#### `touchable_files` (필수)
**의미**: 편집 허용된 파일/디렉토리. 글롭 가능.
- 좋은 예: `src/auth/login.ts`, `tests/auth/**`
- 잘못된 예: `src/**` (사실상 모든 파일 — surgical 원칙 위반)

**왜 강제인가**: Karpathy *Surgical Changes* — 인접 영역 무단 리팩토링 차단.

#### `do_not_touch` (필수, 비어 있어도 명시)
**의미**: 절대 수정 금지. 보호 대상 (인접 도메인, 마이그레이션 등).
- 좋은 예: `src/billing/**`, `migrations/**`, `package.json`
- 비어 있을 땐 명시적으로 `- (없음)` 라고 적기 (누락 X)

#### `linked_ledger` (필수)
**의미**: 작업 전 읽어야 할 ledger 파일 경로. 본문 임베드 X — link only.
- 좋은 예: `.claude/ledger/decisions.md`, `.claude/ledger/current_state.md`

**왜 link만인가**: ledger 변경 시 brief가 stale 안 되도록.

#### `inputs` (선택)
**의미**: 이전 task 산출물·design doc 경로. 의존이 있을 때만.
- 좋은 예: `.claude/workflow/results/T-001.md`, `docs/design.md#api-contract`

#### `project_context` (필수, Codex 호출 시 핵심)
**의미**: CLAUDE.md / 역할 룰 발췌 임베드. self-contained 보장.
- 좋은 예: 도메인·스택·이 task 관련 룰만 발췌 (10~30줄)
- 잘못된 예: CLAUDE.md 전체 복붙 (브리프가 비대 → Codex 토큰 낭비)
- 잘못된 예: 비워둠 (Codex는 `~/.claude/` 못 봄, 호출 간 메모리 없음 → 룰 무시 가능성)

**왜 강제인가**: Codex 자인 — 호출 간 stateless. brief가 self-contained 아니면 룰을 모름.
Claude subagent여도 채우는 게 권장 (컨텍스트 격리 위해).

---

## 3. result.md 강제 7필드

frontmatter 4필드 + 본문 7섹션. **하나라도 누락 시 PM이 partial로 분류, 재작성 요청.**

### 3.1 frontmatter

| 필드 | 값 | 설명 |
|---|---|---|
| `task_id` | brief와 동일 | trace |
| `agent` | brief와 동일 | trace |
| `backend` | `claude` \| `codex` | 실제 실행 백엔드 |
| `status` | `done` \| `partial` \| `blocked` | PM 분류용 |

### 3.2 강제 7필드

#### 1. `Summary` (한 단락)
- acceptance_criteria 충족 여부 명시
- 좋은 예: `JWT 발급/검증 미들웨어를 추가. AC 1·2·3 모두 충족, 테스트 12/12 pass.`
- 잘못된 예: `작업 완료.` (정보량 0)

#### 2. `Files Changed` (경로 + 한 줄)
- 좋은 예: `src/auth/middleware.ts — added: JWT 검증 핸들러`
- 잘못된 예: `여러 파일 수정` (감사 불가)

#### 3. `Tests Run` (테스트명 + pass/fail)
- 자동/수동 구분. 명령어와 결과 명시.
- 좋은 예: `npm test src/auth — pass (12/12)`
- 잘못된 예: `테스트 했음` (재현 불가)

#### 4. `Risks` (위험 + 완화 안)
- 좋은 예: `race condition 가능성 — 단일 인스턴스에선 무영향, 멀티 배포 전 lock 추가 권장`
- 잘못된 예: `없음` 만 (정말 없는지 검토 흔적 X — 최소 "고려한 위험 X 검토 결과 없음" 형태)

#### 5. `Follow-ups` (이번 task 외 후속)
- 좋은 예: `토큰 refresh 엔드포인트는 별도 task로 분리 권장`
- PM은 이걸 backlog 후보로 검토.

#### 6. `escalation_needed` (yes/no + 사유)
- yes 예: `yes — do_not_touch에 명시된 src/billing 수정 필요. 스코프 확장 결정 요청.`
- no 예: `no`
- **왜 강제인가**: PM이 result 읽자마자 routing 결정 가능.

#### 7. `ledger_updates` (영구화 제안)
- 어느 ledger 파일에 어떤 항목을 추가할지 *구체적으로*.
- 좋은 예: `.claude/ledger/decisions.md: "JWT 검증은 미들웨어 레이어" 결정 추가`
- 잘못된 예: `결정사항 있음` (PM이 또 추론해야 함)
- **왜 강제인가**: result 파일은 임시 — 영구 가치 사실은 ledger로 승격해야 보존.

---

## 4. self-contained 원칙 (brief 작성 시)

**Codex 자인 제약**:
- 호출 간 메모리 없음 (`codex exec` 한 번 = stateless 1회 실행)
- `~/.claude/agents/`·`~/.claude/templates/` 자동 로드 X
- 작업 디렉토리 외 파일 읽기 sandbox 제약

**따라서 brief는**:
1. `project_context`에 CLAUDE.md 핵심 발췌 임베드
2. 역할 룰 핵심 발췌 임베드 (전체 X — 토큰 낭비)
3. `linked_ledger`는 link only (Codex가 작업 디렉토리 내라면 읽음)
4. `inputs`도 작업 디렉토리 내 경로만 link

Claude subagent도 같은 형식으로 작성 → 컨텍스트 격리 + 모델 교체 자유.

---

## 5. 양쪽 백엔드 동일 인터페이스 검증 체크리스트

PM이 brief 발행 전 자가검증:

- [ ] frontmatter 3필드 모두 채워짐
- [ ] `goal` 한 문장, verifiable
- [ ] `acceptance_criteria` 모든 항목 관찰 가능 신호
- [ ] `touchable_files` 글롭이 *최소 영역*
- [ ] `do_not_touch` 빈칸 아님 (없으면 `(없음)` 명시)
- [ ] `linked_ledger` 본문 임베드 아닌 경로 link
- [ ] `project_context` 채워짐 (특히 `backend: codex`일 때)
- [ ] brief 끝에 result 7필드 응답 형식 안내 포함

agent가 result 제출 후 PM 검증:

- [ ] frontmatter 4필드 모두 있음
- [ ] 7개 섹션 모두 있음 (빈 placeholder 아님)
- [ ] `escalation_needed` 명시적 yes/no
- [ ] `ledger_updates`가 구체적 (파일명 + 추가 항목)
- [ ] `Tests Run`에 명령어+결과 (재현 가능)

하나라도 미충족 → result `status: partial` 분류, agent 재호출.
