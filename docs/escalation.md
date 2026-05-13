# Escalation 카탈로그 — 트리거의 관찰 가능 신호

> SSOT: ⚡ Escalation 트리거의 관찰 가능 신호 정의 + 게이트 3계층 운영

워크플로우 권위자: [@docs/v0.1-spec.md](v0.1-spec.md) (특히 §8). 본 문서는 spec §8을 *관찰 가능한 신호*로 구체화한다. PM은 이 카탈로그를 룰북처럼 사용한다.

---

## 0. 게이트 3계층 (요약)

| 계층 | 빈도 | 사용자 액션 | PM 액션 |
|---|---|---|---|
| **◆ Fixed Gates** | 프로젝트당 2번 (시작·끝) | spec 승인 / 완료 보고 수신 | brief 1개 생성 (Gate 1) / 통합 리포트 (Gate 2) |
| **⚡ Escalation** | 트리거 발생 시 | 결정 또는 정보 제공 | `escalations/<NN>.md` 작성 후 사용자 응답 대기 |
| **📊 On-demand Status** | 사용자 질의 시만 | "어떻게 돼가?" 질의 | 한 페이지 요약 (current_state 1차 소스) |

회사 비유: 사용자 = CEO, PM = EM/Tech Lead. CEO는 디테일 안 본다. **큰 결정·블로커만 위로 올라간다.**

---

## 1. ⚡ Escalation 트리거 카탈로그

### 1.1 트리거 A — 스코프 변경

**관찰 가능한 신호:**
- Architect의 design.md 또는 backlog.md에 **CLAUDE.md MVP 스코프에 없는 신규 컴포넌트**가 등장
- design.md / brief에 **신규 외부 의존**(라이브러리, 서비스, API) 언급
- UX 산출물에 **사용자가 합의한 화면 목록 외 신규 화면** 추가
- result.md의 Follow-ups가 **현재 backlog 의 task 수보다 큰 수의 신규 task**를 제안
- task 진행 중 Coder가 brief의 acceptance_criteria 외 동작 추가 시도 (Karpathy "Simplicity First" 위반 신호)

**PM 판단 절차:**
1. 신규 항목이 MVP 달성에 필수인가? (필수 아니면 ⚡ 안 올림 — backlog 후순위로)
2. 필수면 사용자 합의 필요한가? (스코프 확장은 항상 yes)
3. yes → escalation 작성

---

### 1.2 트리거 B — 큰 trade-off

**관찰 가능한 신호:**
- 결정의 **되돌리기 비용 ≥ 4시간** (벽시계 추정)
- DB 종류 선택, 인증 방식 선택, 메인 프레임워크 선택, hosting 변경, 데이터 스키마 마이그레이션 결정
- decisions.md 의 기존 결정을 **번복(supersede)** 해야 하는 상황
- Architect의 design.md에 "trade-off"·"alternative considered"·"vs" 같은 비교 표현이 등장
- 동일 사용자 요구를 만족하는 해석이 **2개 이상으로 갈리고 PM이 어느 쪽이 더 사용자 의도에 가까운지 모름**

**PM 판단 절차:**
1. 되돌리기 비용 견적 (Architect result에서 받음 또는 PM이 추정)
2. ≥ 4시간이면 무조건 ⚡
3. < 4시간이지만 ledger의 decisions.md 번복 → 무조건 ⚡

---

### 1.3 트리거 C — 외부 블로커

**관찰 가능한 신호:**
- result.md에 다음 키워드 등장: `missing env var`, `permission denied`, `credential not found`, `network timeout`, `quota exceeded`, `service unavailable`, `403`, `401`, `OAuth required`
- brief에 명시된 외부 서비스 (DB, API, third-party SDK) 응답 없음
- task 실행에 필요한 **사용자 머신의 도구 부재** (예: Docker, Node, 특정 CLI)
- 유료 서비스의 결제 정보·계정 권한 부재

**PM 판단 절차:**
1. PM이 직접 해결 가능? (예: 사용자에게 키 받지 않고 우회 가능한가)
2. 아니면 즉시 ⚡ — Coder를 무한 재시도시키지 말 것

---

### 1.4 트리거 D — 반복 실패

**관찰 가능한 신호:**
- **동일 task에서 Coder result 가 3회 이상 fail** (재시도 카운터 ≥ 3)
- **동일 파일이 2회 이상 재작성됨** (Coder가 같은 파일 surgical 수정에 실패)
- **테스트가 2회 연속 동일 메시지로 fail** (Coder가 test 메시지 해석 실패)
- known_failures.md 에 등록된 패턴이 **같은 프로젝트 내 재발생**
- 단일 task가 벽시계 **30분 초과**

**PM 판단 절차:**
1. 실패 원인이 코드 결함인가, 설계 결함인가, 외부 블로커인가 → 각각 Coder/Architect/User로 분기 (PM 운영 룰 §2)
2. 3회 재시도 후에도 분류 불가 → ⚡ User (PM이 *얇은 결정자*임을 잊지 말 것)

---

### 1.5 트리거 E — PM 자체의 인지 부하 한계 (자기 escalation)

**관찰 가능한 신호:**
- result.md 분류가 PM 운영 룰 §2 의 5초 분기로 분류되지 않음
- 두 agent의 result가 *서로 다른 사실*을 주장하고 어느 쪽이 진실인지 PM이 모름
- sync negotiation pass 1회 후에도 충돌 잔존
- 사용자만 답할 수 있는 도메인 질문 (사업 우선순위, 성능 SLA, 보안 요구 수준)

**PM 판단 절차:**
1. "이 결정은 *얇은* 결정인가, *깊은* 결정인가" 자문
2. 깊은 결정이면 PM이 추측하지 말고 즉시 ⚡

---

## 2. 사용자에게 올라가는 escalation 메시지 형식

### 2.1 파일 위치

`.claude/workflow/escalations/<NN>.md` (NN = 01, 02, ... 영구 보존)

### 2.2 템플릿

```markdown
# Escalation #NN — <한 줄 요약>

> SSOT: 이 escalation 1건의 진리원천. 사용자 응답 후 본 파일에 인라인 추기.

- **트리거 종류:** [A 스코프 변경 | B 큰 trade-off | C 외부 블로커 | D 반복 실패 | E PM 인지부하]
- **발생 task:** T-XXX (또는 N/A)
- **발생 시각:** YYYY-MM-DD HH:MM
- **PM 판단:** 왜 이걸 ⚡로 올렸는지 1~2 문장

## 상황
관찰된 신호 사실만. 추측·주관 금지.

## 옵션
- **A.** <옵션 1> — 비용·결과
- **B.** <옵션 2> — 비용·결과
- **C.** <옵션 3 — 필요 시>

## PM 추천 (있으면)
"A 추천 — 사유 1줄". 추천이 모호하면 비워둘 것.

## 사용자 결정 필요
- [ ] 옵션 선택 (A / B / C)
- [ ] 추가 정보 제공 필요 항목: <목록>

---

## 사용자 응답 (도착 후 PM이 추기)
- **선택:** ?
- **응답 시각:** ?
- **후속 액션:** ?
```

### 2.3 사용자 응답 처리

1. 사용자 응답 도착 → escalation 파일 하단에 추기 (영구 기록)
2. 후속 액션 실행 (다음 brief 작성 / decisions.md 갱신 / backlog 수정)
3. 결정이 영구 가치 → decisions.md 신규 항목으로 승격 + escalations/<NN>.md 로 link

---

## 3. PM 판단 체크리스트 (압축)

result.md를 받았을 때 또는 sync 충돌 시, PM은 다음 5질문을 *순서대로* 점검:

1. **외부 블로커 신호 있는가** (§1.3 키워드) → yes 면 트리거 C → ⚡
2. **스코프 외 항목 등장했는가** (§1.1 신호) → yes 면 트리거 A → ⚡
3. **되돌리기 비용 ≥ 4시간 결정 또는 decisions.md 번복인가** (§1.2) → yes 면 트리거 B → ⚡
4. **재시도 카운터 ≥ 3 이거나 30분 초과인가** (§1.4) → yes 면 트리거 D → ⚡
5. **PM 운영 룰 §2의 5초 분기에 안 맞는가** (§1.5) → yes 면 트리거 E → ⚡

5문 모두 no → ⚡ 안 올림. 다음 task 진행.

---

## 4. 게이트 3계층 운영 가이드

### 4.1 ◆ Fixed Gates

- **Gate 1 (시작) — Spec 승인**
  - 트리거: `/init-project` 직후 / 사용자가 첫 brief 던진 직후
  - 산출: `CLAUDE.md` 정제본 + 초기 backlog (있으면)
  - 사용자 액션: spec 검토 후 "go" 신호
  - PM 액션: Architect 호출 (백로그 모드) 또는 Coder 직행 (단일 작업)

- **Gate 2 (끝) — 완료 보고**
  - 트리거: backlog 모든 task 완료 + 통합 검증 통과
  - 산출: 한 페이지 완료 리포트 (current_state.md 기반 + 데모 가이드)
  - 사용자 액션: 결과 수령
  - PM 액션: ledger 최종 정리, briefs/ results/ archive 정책 적용

### 4.2 ⚡ Escalation

위 §1 ~ §3 참조. **빈도가 너무 잦으면 (예: 단일 프로젝트당 ≥ 10) PM 운영 룰 자체를 사용자가 검토할 신호.**

### 4.3 📊 On-demand Status

- 사용자 질의 패턴: "어떻게 돼가?", "지금 어디?", "진행상황", "status"
- PM 응답: 한 페이지 요약 (PM 운영 룰 §4 의 형식)
- **금지:** 묻지 않은 디테일 자발적 보고, periodic 자동 status 발송 (사용자가 noise 로 인식함)

---

## 5. anti-pattern (PM이 절대 하지 말 것)

- **silent fail** — 트리거 신호 감지하고 escalation 없이 우회
- **gold-plated escalation** — 사실 없는 추측·여러 페이지 분석으로 사용자 시간 낭비
- **escalation 누락 후 자체 결정** — "사용자 바쁠 것 같으니 내가 결정" — *얇은 결정자* 원칙 위배
- **escalation spam** — 사소한 결정까지 ⚡ — §3 체크리스트 준수
- **escalation 후 응답 무시** — 사용자 결정을 ledger·후속 brief에 반영하지 않음
