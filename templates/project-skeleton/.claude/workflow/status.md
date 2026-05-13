> SSOT: On-demand 상태 응답 (한 페이지 요약)

<!--
이 파일은 사용자가 "어떻게 돼가?" / "📊 status" 요청 시 PM이 갱신·제시하는 한 페이지 요약이다.
평소엔 stale해도 무방 — 요청 시점에 PM이 current_state.md + backlog.md + 최근 result들을 종합해 갱신한다.

원칙:
- 한 화면 안에 들어오는 분량 (스크롤 없이 일별)
- 사용자=CEO 관점 — 디테일 X, "지금 큰 그림" + "막힌 것" + "다음 마일스톤"
- 갱신 시각 명시 (stale 여부 판단)
-->

## Snapshot
**As of**: <YYYY-MM-DD HH:MM>
**Phase**: <init | spec | design | build | verify | done>
**Health**: <green | yellow — 주의 / red — 블로커>

## Progress
<!-- 백로그 대비 진척. 숫자 + 한 줄 정성 평가. -->
- **Done / Total**: 0 / 0
- **In Progress**: <T-NNN: <한 줄> | 없음>
- **Recent Wins** (최근 3건):
  - <YYYY-MM-DD>: <성과 한 줄>

## Blockers / Risks
<!-- 사용자 결정이 필요한 항목 우선. 없으면 "없음". -->
- **Needs User Decision**: <없음 | 항목>
- **Risks Watching**: <없음 | 항목>

## Next Milestone
<!-- 다음 ◆ Gate까지 남은 작업 — 한 줄. -->
**Target**: <예: GATE 2 (MVP 완료 보고) — 남은 태스크 N개>

## Recent Decisions
<!-- decisions.md(ADR) 최근 항목 link만. 본문 복제 금지. -->
- <ADR-001>: <한 줄 제목> — `.claude/ledger/decisions.md`
