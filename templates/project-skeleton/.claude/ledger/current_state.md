> SSOT: 현재 진행 상태 (한 페이지)

<!--
이 파일은 "지금 어디까지 왔는가"의 권위 문서다.
한 페이지 분량 유지 — 길어지면 오래된 정보를 제거하거나 decisions.md/ADR로 승격.
PM이 태스크 상태 변화·게이트 통과·블로커 발생 시 즉시 갱신한다.
사용자가 📊 status를 요청하면 이 파일이 응답의 1차 소스다.
-->

## Phase
<!-- 현재 단계: init / spec / design / build / verify / done -->
**Current Phase**: <init>

**Phase History**:
- <YYYY-MM-DD>: init 시작

## Active Task
<!-- 지금 in-flight 인 단일 태스크. 동시에 여러 개면 병렬 표기. -->
- **Task ID**: <T-NNN | none>
- **Owner Agent**: <Architect | Coder | Tester | Reviewer | UX | none>
- **Goal (한 줄)**: <목표>
- **Started**: <YYYY-MM-DD HH:MM>
- **Brief**: `.claude/workflow/briefs/<id>.md`

## Recent Activity
<!-- 최근 5건 이내. 새 항목은 위에 prepend, 오래된 건 제거 또는 ADR 승격. -->
- <YYYY-MM-DD>: project skeleton 시드 — `/init-project` 실행 완료

## Blockers
<!--
현재 진행을 막는 외부/내부 블로커.
없으면 "없음". 있으면 ⚡ escalation으로 사용자에게 보고된 상태인지 표기.
-->
- **Open Blockers**: 없음
- **Escalated to User**: 없음

## Next Step
<!-- PM이 직후에 할 다음 행동 — 한 줄. -->
**Next**: GATE 1 (spec 정제) — 사용자와 도메인·스택·MVP 합의
