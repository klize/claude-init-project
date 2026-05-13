---
task_id: T-NNN              # <!-- 예: T-001. 프로젝트 내 unique. backlog.md와 매칭 -->
agent: coder                # <!-- architect | ux-designer | coder | tester | reviewer -->
backend: claude             # <!-- claude | codex. Codex일 때 self-contained 더 엄격히 -->
---

> SSOT: brief 표준 스키마 — 필드 정의는 `~/.claude/docs/schemas.md` 참조

# T-NNN — <한 줄 작업명>

## goal
<!-- 한 문장. "X를 Y하게 만든다." 형태. 모호한 형용사 금지. -->

## acceptance_criteria
<!-- verifiable 체크리스트. 각 항목은 객관적으로 판정 가능해야 함. 테스트/관찰 가능 신호로 작성. -->
- [ ] <criterion 1 — 예: `npm test` 통과>
- [ ] <criterion 2 — 예: `/api/users` GET 200 응답>
- [ ] <criterion 3>

## touchable_files
<!-- 이 task에서 편집 허용된 파일/디렉토리. 글롭 가능. 이 외 수정 시 surgical-changes 위반. -->
- `src/foo/bar.ts`
- `tests/foo/bar.test.ts`

## do_not_touch
<!-- 절대 수정 금지. 보호 대상 명시 (의존 모듈, 인접 도메인 등). -->
- `src/auth/**`
- `migrations/**`

## linked_ledger
<!-- 작업 전 반드시 읽어야 할 ledger 경로. brief 본문 임베드 X — link only. -->
- `.claude/ledger/decisions.md`
- `.claude/ledger/current_state.md`

## inputs
<!-- 이전 task 산출물 경로 (있을 때만). brief 작성자가 명시적으로 link. -->
- `.claude/workflow/results/T-NNM.md`
- `docs/design.md#section-x`

## project_context
<!--
Codex 호출 시 self-contained 보장 핵심 필드.
호출 간 메모리 없으므로 CLAUDE.md/룰 발췌를 여기 임베드.
Claude subagent라도 채우는 게 권장 (컨텍스트 격리 유지).
-->

### CLAUDE.md 발췌 (도메인·스택·룰)
```
<!-- CLAUDE.md에서 이 task에 필요한 부분만 발췌 (전체 복붙 금지) -->
```

### 역할 룰 발췌
```
<!-- ~/.claude/agents/<role>.md 핵심 룰 발췌 (Codex 호출 시 필수) -->
```

---

## 응답 형식
result는 `~/.claude/templates/result.md` 강제 7필드를 따른다.
파일 경로: `.claude/workflow/results/T-NNN.md`
