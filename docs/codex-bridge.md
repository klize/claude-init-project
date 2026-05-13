# Codex 호출 패턴 (codex-bridge)

> SSOT: PM이 Codex backend agent를 호출할 때의 표준 패턴.
> brief/result 스키마는 `./schemas.md` 참조.
> 워크플로우 전체는 `./v0.1-spec.md` §4·§10 참조.

---

## 1. Codex가 적합한 역할

| 역할 | Codex fit | 이유 |
|---|---|---|
| Coder | ✅ 강한 fit | 자인 코딩 강점, surgical 변경에 적합 |
| Reviewer | ✅ second opinion | Claude와 다른 모델 시각 — bias 분산 |
| Tester | △ 자동 테스트만 | 테스트 작성·실행은 가능, 통합 판단은 Claude |
| Architect | ❌ | cross-agent memory 약점, 큰 그림 weaker |
| UX Designer | ❌ | 시각·플로우 설계 부적합 |

backend 매핑은 `./v0.1-spec.md` §10.

---

## 2. Codex 자인 제약 (꼭 알 것)

1. **호출 간 메모리 X** — `codex exec` 매 호출은 stateless 1회 실행. 세션 컨텍스트 누적 안 됨.
2. **`~/.claude/` 자동 로드 안 함** — agent 룰·템플릿이 자동 주입되지 않음 → brief에 임베드해야 함.
3. **Sandbox** — 기본 read-only면 implement task 불가. write 필요 task는 `--sandbox workspace-write` 또는 적절한 모드 명시.
4. **컨텍스트 윈도우** — 모델별 다름. 큰 brief는 토큰 낭비 + truncate 위험. CLAUDE.md 전체 복붙 금지, 핵심만 발췌.
5. **Ownership 명시** — `touchable_files`/`do_not_touch` 강하게 강조. Codex는 인접 파일 추론 수정 경향이 Claude보다 강함.

---

## 3. 표준 호출 패턴 (한 줄 요약)

```bash
{ project_context + role_rules + brief } | codex exec [opts] > result.md
```

**핵심**: 표준 stdin으로 self-contained 컨텍스트 주입. 출력은 `results/<id>.md`로 직접 redirect.

---

## 4. 실전 호출 예시

### 4.1 Coder 호출 (가장 빈번)

```bash
{
  echo "## Project Context"
  cat CLAUDE.md
  echo ""
  echo "## Coder Rules (Karpathy 4원칙 베이스)"
  sed -n '/^# 0\. 베이스/,$p' ~/.claude/agents/coder.md
  echo ""
  echo "## Brief"
  cat .claude/workflow/briefs/T-001.md
  echo ""
  echo "## 응답 형식 (강제)"
  echo "result.md 강제 7필드 — Summary / Files Changed / Tests Run / Risks / Follow-ups / escalation_needed / ledger_updates — 로 답하라."
} | codex exec --skip-git-repo-check > .claude/workflow/results/T-001.md
```

### 4.2 Reviewer 호출 (second opinion)

```bash
{
  echo "## Project Context"
  cat CLAUDE.md
  echo ""
  echo "## Reviewer Rules"
  cat ~/.claude/agents/reviewer.md
  echo ""
  echo "## Brief"
  cat .claude/workflow/briefs/T-002-review.md
  echo ""
  echo "## Coder Result (검토 대상)"
  cat .claude/workflow/results/T-001.md
  echo ""
  echo "## Diff (변경 영역)"
  git diff HEAD~1 -- src/auth/
  echo ""
  echo "## 응답 형식"
  echo "result.md 강제 7필드로 답하라. Risks 섹션에 edge case·integration risk 집중."
} | codex exec --skip-git-repo-check -m gpt-5-codex > .claude/workflow/results/T-002-review.md
```

### 4.3 Tester 호출 (자동 테스트 작성·실행)

```bash
{
  echo "## Project Context"
  cat CLAUDE.md
  echo ""
  echo "## Tester Rules"
  cat ~/.claude/agents/tester.md
  echo ""
  echo "## Brief"
  cat .claude/workflow/briefs/T-003-test.md
  echo ""
  echo "## 응답 형식"
  echo "result.md 강제 7필드. Tests Run 섹션은 명령어와 pass/fail 정확히."
} | codex exec --sandbox workspace-write --skip-git-repo-check > .claude/workflow/results/T-003-test.md
```

---

## 5. 옵션 가이드

| 옵션 | 용도 |
|---|---|
| `--skip-git-repo-check` | git repo 아닌 디렉토리에서도 실행 |
| `--sandbox workspace-write` | 파일 쓰기 필요 task (coder/tester) |
| `--sandbox read-only` | 검토만 (reviewer) — 기본값 의존 X, 명시적 권장 |
| `-m <model>` | 모델 선택 (아래 §6) |
| `-c <key=val>` | 임시 config override |

---

## 6. 모델 선택 (`-m`) 가이드

| 상황 | 권장 모델 |
|---|---|
| 일반 coder task | `gpt-5-codex` (코딩 특화) |
| 복잡 reasoning 필요 reviewer | `gpt-5` 또는 `o4` 계열 |
| 빠른 단순 fix | `gpt-5-codex` 기본 |
| 토큰 절약 필요 large repo | mini 계열 |

**룰**: brief가 self-contained 잘 됐으면 모델 의존성 적음. 모호 task일수록 강한 모델.

---

## 7. brief 끝 강제 안내 (output 구조화)

Codex는 자유 형식으로 답하기 쉬움 → brief 끝에 result 형식 명시 필수:

```
## 응답 형식 (강제)
다음 7필드를 정확히 이 순서로 작성하라:
1. Summary (한 단락)
2. Files Changed (경로 + 한 줄)
3. Tests Run (명령어 + pass/fail)
4. Risks (위험 + 완화 안)
5. Follow-ups (후속 제안)
6. escalation_needed (yes|no + 사유)
7. ledger_updates (어느 ledger에 어떤 항목)
frontmatter 4필드(task_id, agent, backend: codex, status)도 포함.
```

PM은 result 받아 7필드 검증 — 누락 시 재호출 (`./schemas.md` §5 체크리스트).

---

## 8. 안티패턴

- ❌ CLAUDE.md 전체 복붙 (토큰 낭비, truncate 위험)
- ❌ `project_context` 비워둠 (Codex가 룰 모름 → 인접 파일 무단 수정)
- ❌ `touchable_files` 광범위 글롭 (`src/**`) — Codex는 더 공격적으로 수정
- ❌ brief 끝 응답 형식 안내 누락 — Codex가 자유 형식으로 답해서 PM 재처리 폭증
- ❌ write 필요 task에 read-only sandbox — 침묵 실패
- ❌ Codex result를 PM 컨텍스트에 통째 로드 — file-based 원칙 위반, 토큰 폭증

---

## 9. PM 워크플로우 한 사이클

```
1. PM이 brief 작성 → .claude/workflow/briefs/T-NNN.md
2. backend 결정 (claude subagent vs codex)
3. codex 시: §4 패턴으로 호출, 결과 .claude/workflow/results/T-NNN.md
4. PM이 result.md 읽음 (Summary + escalation_needed + ledger_updates 우선)
5. 7필드 검증 (./schemas.md §5)
6. escalation_needed=yes → user에게 ⚡ 또는 다른 agent routing
7. ledger_updates 검토 → 승격할 항목 ledger 반영
8. 다음 task로
```
