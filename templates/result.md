---
task_id: T-NNN              # <!-- brief의 task_id와 동일 -->
agent: coder                # <!-- brief의 agent와 동일 -->
backend: claude             # <!-- 실제 실행 백엔드 -->
status: done                # <!-- done | partial | blocked -->
---

> SSOT: result 표준 스키마 (강제 7필드) — 정의는 `~/.claude/docs/schemas.md` 참조

# T-NNN — <brief 제목 그대로>

## Summary
<!--
한 단락 (3~5문장). 무엇을 했고, 왜 그렇게 했는지.
"acceptance_criteria 중 X, Y는 충족, Z는 미충족" 식으로 명확히.
예시:
> 사용자 인증 미들웨어를 `src/auth/middleware.ts`에 추가하고
> JWT 토큰 검증 로직을 통합. 만료 토큰은 401 반환. 모든 acceptance_criteria 충족.
-->

## Files Changed
<!-- 경로 + 한 줄 변경 요약. 추가/수정/삭제 표시. -->
- `src/foo/bar.ts` — <added: 새 핸들러 X>
- `tests/foo/bar.test.ts` — <modified: 케이스 3개 추가>
- `src/baz.ts` — <deleted: deprecated, Y로 대체>

## Tests Run
<!-- 실행한 테스트와 결과. 자동·수동 구분. 명령어와 결과 명시. -->
- `npm test src/foo` — pass (12/12)
- `curl -X GET http://localhost:3000/api/users` — pass (200 OK)
- manual smoke: 로그인 후 dashboard 진입 — pass

## Risks
<!-- 위험 + 완화 안. "없음"이라도 명시. 알려진 미해결 사항 포함. -->
- <위험 1>: <완화 안 / mitigation>
- 예: 동시 요청 시 race condition 가능 — 단일 인스턴스 환경에선 영향 없음, 멀티 인스턴스 배포 전 lock 추가 필요

## Follow-ups
<!-- 이번 task 외 후속 제안. 새 backlog 항목 후보. PM이 판단해 backlog 승격. -->
- <제안 1 — 예: 토큰 refresh 엔드포인트 분리>
- <제안 2 — 예: rate limiting 추가>

## escalation_needed
<!-- yes | no + 사유. yes면 PM이 즉시 user에게 ⚡ 또는 다른 agent에 routing 결정. -->
no
<!-- yes 예시:
yes — `do_not_touch`에 명시된 `src/auth/**`를 수정해야 acceptance_criteria 충족 가능. 스코프 확장 결정 필요.
-->

## ledger_updates
<!--
영구화 제안. result 자체는 임시 — 영구 가치 사실은 ledger로 승격해야 보존됨.
"어느 ledger 파일에 어떤 항목을 추가할지" 구체적으로.
PM이 검토 후 실제 ledger에 반영.
-->
- `.claude/ledger/decisions.md`: "JWT 검증은 미들웨어 레이어에서 수행 (라우터 레벨 X)" 결정 추가
- `.claude/ledger/current_state.md`: "auth 미들웨어 동작 중" 항목 추가
- `.claude/ledger/interfaces.md` (신규 생성 제안): `Authorization: Bearer <jwt>` 헤더 계약
<!-- 없으면: "없음" -->
