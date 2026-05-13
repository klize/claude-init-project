> SSOT: 프로젝트 영구 의사결정 (ADR)

<!--
이 파일은 "왜 이 선택을 했는가"의 권위 문서다 (ADR — Architecture Decision Record).
한 번 합의된 결정은 여기에만 기록되고, 다른 곳에선 link로 참조한다.

승격 룰:
- result.md의 `ledger_updates`에서 영구 가치 사실이 제안됨
- PM이 검토 후 여기에 ADR-NNN 항목으로 추가
- 번호는 단조 증가 (ADR-001, ADR-002, ...)

ADR 형식:
- Context: 어떤 상황·제약 때문에 결정이 필요했는가
- Decision: 무엇을 선택했는가 (대안 대비 명시)
- Consequences: 이 선택의 결과·trade-off (긍정/부정 모두)
-->

## ADR-001: claude-init-project harness 채택
<!-- /init-project 실행 시 PM이 채울 첫 ADR placeholder -->

### Context
<!--
- 새 프로젝트를 빈 디렉토리에서 시작
- 다중 에이전트(PM·Architect·UX·Coder·Tester·Reviewer) 협업이 필요
- 컨텍스트 격리·게이트·산출물 통신 매체가 필요
-->
<프로젝트 시작 시점에 PM이 기록>

### Decision
<!--
- claude-init-project v0.1 harness를 도입
- 파일 기반 통신(briefs/results), ledger 영속 메모리, 3계층 게이트 사용
- 역할/룰 SSOT는 `~/.claude/agents/`에 의존
-->
<선택한 결정 명시>

### Consequences
<!--
- (+) 컨텍스트 절약, model-agnostic, git 회고 가능
- (+) 사용자=CEO 모드 — 디테일 위임, 큰 결정·블로커만 위로
- (-) 파일 I/O 오버헤드, 산출물 정리 부담 (PM이 cleanup 책임)
- (-) 룰 변경 시 글로벌 ~/.claude/agents/ 동기화 필요
-->
<+/- 모두 명시>

---

<!-- 이후 ADR은 아래에 ADR-002, ADR-003 ... 으로 추가 -->
