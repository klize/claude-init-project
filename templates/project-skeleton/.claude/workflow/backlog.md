> SSOT: 프로젝트 태스크 백로그

<!--
이 파일은 Architect가 design.md를 분해해 만든 태스크 목록의 권위 문서다.
PM은 여기서 태스크를 선택해 brief로 변환하고 agent에게 디스패치한다.

형식:
| ID    | Title                            | Status      | Owner     | Notes |
|-------|----------------------------------|-------------|-----------|-------|

- ID: T-001부터 단조 증가, zero-padded 3자리 (T-001, T-012, T-103)
- Title: 명령형 한 줄 (예: "사용자 인증 엔드포인트 구현")
- Status: todo | in_progress | blocked | review | done | dropped
- Owner: 대상 agent 역할 (architect/ux/coder/tester/reviewer) — 미지정 시 "-"
- Notes: 의존성·블로커·brief 경로 등 한 줄 메모

룰:
- 새 태스크는 todo로 추가, 상단(최신)이 아니라 ID 순서로 정렬 유지
- status 변경은 PM 권한 (agent는 result.md로 보고 → PM이 갱신)
- dropped는 삭제 대신 표시 — 회고용 흔적 보존
-->

## Tasks

| ID | Title | Status | Owner | Notes |
|----|-------|--------|-------|-------|
<!-- 예시 (실제 태스크 채워지면 삭제):
| T-001 | 도메인 모델 설계 | todo | architect | brief 미작성 |
| T-002 | 로그인 UI 와이어프레임 | todo | ux | T-001 의존 |
-->

## Conventions
- 의존성 표기는 Notes에 "depends: T-001" 형태로
- 동일 파일 동시 수정 금지 — Notes에 "touches: src/auth/**" 명시 권장
- 완료된 태스크의 result는 `.claude/workflow/results/<id>.md`에 보존, 영구 가치 사실은 ledger로 승격
