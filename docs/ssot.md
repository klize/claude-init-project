# SSOT 매트릭스 — Single Source of Truth 권위자 정의

> SSOT: 정보 종류별 권위자 매핑 (이 문서 자체가 SSOT 룰의 SSOT)

워크플로우 SSOT는 [@docs/v0.1-spec.md](v0.1-spec.md). 본 문서는 spec §7 표를 **권위자별 운영 룰**로 확장한다. 같은 사실이 두 파일에 등장하는 순간 한쪽은 deprecated 처리해야 한다.

---

## 0. 핵심 원칙 3개

1. **같은 사실 두 곳 금지** — 사실 1개 = 권위자 파일 1개. 다른 파일은 link만.
2. **권위자 파일 헤더에 SSOT 표기** — 모든 권위자 파일은 첫 번째 본문 줄에 `> SSOT: <영역>` 명시.
3. **agent는 권위자 파일만 신뢰** — brief에 발췌가 박혀 있으면 brief 우선 (agent가 권위자 파일을 다시 fetch 하지 않음, 컨텍스트 절약).

---

## 1. 권위자 매트릭스 (확장판)

### 1.1 `CLAUDE.md` — 프로젝트 정체성·도메인·스택·룰

- **담는 것:** 프로젝트 한 줄 정의, 도메인 용어, 의존 스택, 코딩 컨벤션, UI 표면 유무, MVP 스코프, 사용자 제약
- **안 담는 것:** 진행 상태(→ current_state.md), 영구 의사결정의 근거(→ decisions.md), task 분해(→ backlog.md), brief/result(→ workflow/)
- **갱신 권한:** PM (사용자 ◆ Gate 1 승인 후), 그 외 agent는 read-only
- **갱신 트리거:** 사용자가 명시 요청 / Gate 2 직후 결과 반영 시점
- **다른 곳에서 참조:** `@CLAUDE.md` 형태 link만. 발췌 임베드는 brief 작성 시점에 PM이 직접 수행 (Codex self-contained 보장 목적)

### 1.2 `.claude/ledger/decisions.md` — 영구 의사결정 (ADR)

- **담는 것:** "왜 이 선택을 했는가". DB 선택, 아키텍처 분기, 라이브러리 결정, 정책 결정. 형식: 결정·맥락·대안·근거·되돌리기 비용
- **안 담는 것:** 임시 task의 코드 결정, 변수명·파일명 같은 cosmetic
- **갱신 권한:** PM 만 (result.md의 `ledger_updates` 제안을 PM이 승격 결정)
- **갱신 트리거:**
  - result.md ledger_updates 중 "되돌리기 비용 1시간 초과" 항목
  - Architect의 design.md에 등장한 trade-off 결정
  - ⚡ Escalation 응답에서 사용자가 내린 결정
- **다른 곳에서 참조:** `link 만` (예: backlog.md task에서 `decisions.md#D-007` 참조)
- **append-only 원칙:** 기존 결정은 수정 금지. 번복 시 새 항목 + "Supersedes D-NNN" 명시

### 1.3 `.claude/ledger/current_state.md` — 한 페이지 현재 상태

- **담는 것:** 현재 단계, 진행 중 task, 완료/미완 카운트, 최근 3개 결정 link, 활성 블로커, 다음 게이트
- **안 담는 것:** 과거 history (→ git log), 디테일한 task 진행 (→ backlog.md, results/)
- **갱신 권한:** PM (자동), 모든 task 종료 시점에 갱신 의무
- **갱신 트리거:** result.md 수신 시 매번
- **다른 곳에서 참조:** PM이 📊 Status 응답 작성 시 1차 소스. agent는 참조하지 않음

### 1.4 `.claude/ledger/interfaces.md` — API/데이터 계약 (조건부 신설)

- **담는 것:** 다중 컨슈머가 의존하는 API 시그니처·데이터 스키마·이벤트 페이로드
- **안 담는 것:** 단일 컨슈머만 쓰는 내부 함수 시그니처
- **갱신 권한:** PM이 승격 결정. 제안은 Architect·Coder가 result에 표시
- **갱신 트리거:** 동일 인터페이스 컨슈머 수 ≥ 2 도달 시 신설
- **신설 안 했을 땐?** Architect의 design.md에만 존재. 컨슈머 1명일 때는 design.md가 임시 권위자

### 1.5 `.claude/ledger/known_failures.md` — 반복 실패 카탈로그 (조건부 신설)

- **담는 것:** "이 패턴으로 N번 깨졌음, 회피 방법은 X" — 미래 task의 brief에 임베드
- **갱신 권한:** PM
- **갱신 트리거:** 동일 패턴 실패 ≥ 2회 관찰 시 신설

### 1.6 `~/.claude/agents/<role>.md` — 역할 정의 (글로벌)

- **담는 것:** 프로젝트 무관한 역할 행동 규약 (Coder의 Karpathy 4원칙, Architect의 산출물 형식 등)
- **안 담는 것:** 특정 프로젝트의 도메인·스택 (→ CLAUDE.md)
- **갱신 권한:** 사용자 (직접 편집), agent 자체는 자기 정의 수정 금지
- **프로젝트별 override:** `<project>/.claude/agents/<role>.md` 가 있으면 글로벌 비활성 (Claude Code 기본 동작)

### 1.7 `~/.claude/agents/_pm-rules.md` — PM 운영 룰

- **담는 것:** PM의 라우팅·triage·sync·status·ledger 룰
- **갱신 권한:** 사용자
- **참조 방식:** 새 프로젝트의 `CLAUDE.md`에서 `@~/.claude/agents/_pm-rules.md` link만

### 1.8 `~/.claude/templates/{brief,result}.md` — 통신 스키마

- **담는 것:** brief/result 의 필드 정의·샘플
- **갱신 권한:** 사용자
- **사용처:** brief/result 작성 시 schema 참조만, 임베드 X

### 1.9 `.claude/workflow/briefs/<id>.md` — 단발 작업 명세

- **담는 것:** 1회성 task 명세
- **권위자성:** **그 task 한정의 권위자**. 종료 후 영구 가치 X
- **cleanup 가능:** 완료된 brief는 보관/삭제 정책에 따라 정리 가능

### 1.10 `.claude/workflow/results/<id>.md` — 단발 작업 결과

- **담는 것:** task 결과 7필드 (Summary / Files Changed / Tests Run / Risks / Follow-ups / escalation_needed / ledger_updates)
- **권위자성:** **그 task 한정**. 영구 가치 사실은 ledger 승격 후 result는 임시물
- **cleanup 가능:** ledger 승격 완료 후 cleanup 가능 (단 git history는 남김)

### 1.11 `.claude/workflow/backlog.md` — task 분해 결과

- **담는 것:** Architect가 만든 task 목록·의존성·우선순위
- **갱신 권한:** Architect (생성 시), PM (Follow-ups 추가 시)
- **갱신 트리거:** 새 design.md 도출 시 / result의 Follow-ups가 신규 task 제안 시

### 1.12 `.claude/workflow/escalations/<NN>.md` — Escalation 기록

- **담는 것:** ⚡ 사용자에게 올라간 escalation 의 영구 기록
- **갱신 권한:** PM (생성), 사용자 (응답 추가)
- **참조:** [@docs/escalation.md](escalation.md)

---

## 2. "같은 사실 두 곳 금지" — 강제 룰

### 2.1 발견 시 처리 절차

1. PM 또는 agent가 "같은 사실이 A·B 두 파일에 있다" 감지
2. 매트릭스 §1로 권위자 결정 (어느 쪽이 SSOT 인가)
3. 비-권위자 쪽은:
   - 사실을 삭제하고 권위자 파일로 link 교체 (예: `→ .claude/ledger/decisions.md#D-007`)
   - 또는 deprecated 마킹 + 권위자 link
4. 처리 결과를 result.md의 `ledger_updates` 또는 escalation 으로 기록

### 2.2 자주 발생하는 중복 패턴 (선제적 차단)

| 중복 패턴 | 권위자 | 다른 쪽 처리 |
|---|---|---|
| 스택 정보가 CLAUDE.md + design.md 양쪽에 | CLAUDE.md | design.md 는 link |
| 결정 근거가 decisions.md + result.md 양쪽에 | decisions.md | result는 ledger_updates 로만 제안 |
| 진행 상태가 current_state.md + status.md 양쪽에 | current_state.md | status.md 는 사용자 view 용으로만 별도 — 사실은 current_state 에서 읽어 렌더 |
| API 시그니처가 design.md + interfaces.md 양쪽에 | interfaces.md (컨슈머 ≥ 2 시) / design.md (컨슈머 1) | 한 쪽만 |

### 2.3 검증 시점

- PM이 sync 단계에서 (Architect/UX 산출 후) 1차 검증
- Reviewer가 코드 리뷰 시 doc·code 정합성 2차 검증
- ◆ Gate 2 직전에 PM이 최종 검증

---

## 3. 헤더 SSOT 표기 표준

모든 권위자 파일은 다음 형식을 1번째 본문 줄에 둔다:

```markdown
# <문서 제목>

> SSOT: <이 파일이 권위자인 영역>

<본문>
```

예시:
- `CLAUDE.md`: `> SSOT: 프로젝트 정체성·도메인·스택·코딩 컨벤션`
- `decisions.md`: `> SSOT: 영구 의사결정 (ADR)`
- `_pm-rules.md`: `> SSOT: PM(Main Claude) 운영 룰`

**비권위자 파일에는 SSOT 표기 금지.** 대신 헤더에 link 박는다:

```markdown
> 권위자: [@CLAUDE.md](CLAUDE.md). 이 파일은 발췌·뷰일 뿐 사실의 진리원천 아님.
```

---

## 4. agent의 신뢰 정책

- **brief에 발췌가 있으면 brief 우선** — Codex self-contained 보장. agent가 권위자 파일을 다시 읽으면 안 됨 (컨텍스트 낭비).
- **brief에 없는 사실이 필요하면** → result.md에 `escalation_needed: yes` + "이 사실 필요" 명시. PM이 다음 brief에 임베드.
- **권위자 파일 직접 수정 금지** — 모든 영구 변경은 result.md 의 `ledger_updates` 경유 → PM 승격.

---

## 5. cleanup 정책 (참고)

| 대상 | 보관 | cleanup 시점 |
|---|---|---|
| briefs/ results/ | 영구 (git) | task 완료 + ledger 승격 후 N주 (프로젝트별 결정) |
| escalations/ | 영구 | 절대 cleanup 금지 |
| ledger/* | 영구 | 절대 cleanup 금지 |
| backlog.md | 영구 | 단 완료 task는 archive 섹션으로 이동 가능 |
