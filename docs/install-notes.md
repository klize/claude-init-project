> SSOT: SessionStart hook 설치·머지·검증·비활성화 가이드 (Task #7)
>
> 상위 spec: `./v0.1-spec.md` §13 (init-project UX) · 설치 일반 §12

# install-notes.md — SessionStart hook 머지 가이드

빈 디렉토리에서 `claude` 켜면 자동으로 `/init-project` 사용법을 안내하는 hook.
사용자 머신의 `~/.claude/settings.json`에 머지된다.

---

## 1. 무엇이 설치되는가

- 파일: `hooks/settings-snippet.json` (이 저장소)
- 설치 대상: `~/.claude/settings.json` 의 `hooks.SessionStart` 배열
- 트리거: `matcher: "startup"` — `claude` 새 세션 시작 시 1회
- 동작: 현재 cwd가 "빈 프로젝트 디렉토리"로 판정되면 `/init-project` 사용 안내를 system context로 주입

### 빈 디렉토리 판정 규칙

다음 중 **하나라도** 존재하면 → 안내 띄우지 **않음** (= 기존 프로젝트로 간주):

| 신호 | 의미 |
|---|---|
| `.claude/` (디렉토리) | 이미 init된 프로젝트 |
| `.git/` | 버전관리 중 |
| `package.json` | Node 프로젝트 |
| `Cargo.toml` | Rust 프로젝트 |
| `pyproject.toml` | Python 프로젝트 |
| `go.mod` | Go 프로젝트 |
| `src/` 또는 `lib/` | 일반적인 코드 디렉토리 구조 |

위 신호가 **모두 없으면** → 빈 디렉토리로 판정 → 안내 출력.

설계 의도: 강한 신호 소수만 사용 (1~2개로 단순). 빈 디렉토리(=새 프로젝트 시작 직전) 외에는 절대 끼어들지 않는 게 우선.

---

## 2. 설치

### 2.1 자동 설치 (권장)

저장소 루트의 install 스크립트가 자동으로 머지한다 (Task #8 산출물 — 실제 동작은 install.sh / install.ps1 참조).

```bash
# macOS / Linux
./install.sh

# Windows PowerShell
.\install.ps1
```

자동 머지 동작 (예약):
1. `~/.claude/settings.json` 없으면 → 새로 만들고 snippet의 `hooks` 통째로 복사
2. 있으면 → `hooks.SessionStart` 배열에 우리 항목 append (matcher가 같은 기존 항목과 중복되지 않게 식별 키로 검사)
3. 식별 키: hook command 안의 문자열 `claude-init-project SessionStart` 마커 (또는 install 스크립트가 별도 메타필드 사용 — Task #8 결정)
4. 백업: 머지 전 `~/.claude/settings.json.bak.<timestamp>` 자동 생성

### 2.2 수동 설치 — jq 사용 (macOS / Linux)

```bash
SNIPPET=~/claude-init/hooks/settings-snippet.json
SETTINGS=~/.claude/settings.json

# 백업
[ -f "$SETTINGS" ] && cp "$SETTINGS" "$SETTINGS.bak.$(date +%s)"

# settings.json 없으면 생성
[ -f "$SETTINGS" ] || echo '{}' > "$SETTINGS"

# SessionStart 배열에 우리 항목 append
jq --slurpfile snip "$SNIPPET" '
  .hooks //= {} |
  .hooks.SessionStart //= [] |
  .hooks.SessionStart += $snip[0].hooks.SessionStart
' "$SETTINGS" > "$SETTINGS.tmp" && mv "$SETTINGS.tmp" "$SETTINGS"
```

### 2.3 수동 설치 — 텍스트 에디터

1. `~/.claude/settings.json` 열기 (없으면 `{}` 로 새 파일)
2. `hooks.SessionStart` 배열 만들거나 찾기
3. `hooks/settings-snippet.json`의 `hooks.SessionStart` 배열 항목들을 그대로 붙여넣기

머지 결과 예 (사용자가 이미 다른 hook 갖고 있던 경우):

```json
{
  "permissions": { "...": "..." },
  "hooks": {
    "PreToolUse": [ /* 사용자 기존 */ ],
    "SessionStart": [
      /* 사용자 기존 항목들 ... */,
      {
        "matcher": "startup",
        "hooks": [
          { "type": "command", "timeout": 5, "command": "bash -c '...'" }
        ]
      }
    ]
  }
}
```

**주의:** `settings-snippet.json` 파일 *전체*를 settings.json에 복사하면 안 된다. `hooks` 키 안의 SessionStart 항목만 머지.

---

## 3. 동작 확인

```bash
mkdir /tmp/claude-test-empty && cd /tmp/claude-test-empty
claude
```

세션 시작 직후 시스템 컨텍스트로 다음이 주입되어야 한다:

```
🌱 빈 디렉토리네요. /init-project <name> 형식으로 새 프로젝트 셋업을 시작할 수 있어요.
본문에 도메인·스택·UI·제약 등 컨텍스트를 같이 적어주시면 자동 파싱합니다.

예:
  /init-project myapp
  B2B SaaS for inventory. Stack: Next.js + Supabase. UI: 웹+모바일.
```

### 부정 확인 (안내가 뜨지 않아야 함)

```bash
cd ~/some-existing-project    # package.json / .git 등 있는 곳
claude
```

→ 안내 없음. 평소대로 세션 시작.

### Hook 자체가 등록됐는지 확인

```bash
claude    # 세션 안에서
> /hooks
```

`SessionStart` 항목에 우리 command가 보이면 OK.

---

## 4. 비활성화 / 제거

### 4.1 일시적으로 끄기

`~/.claude/settings.json`을 열어 우리 항목의 `matcher` 옆에 `"disabled": true` 추가 — 가 아니라, 그냥 해당 항목 통째로 주석 처리할 수 없으므로 제거하거나 SessionStart 배열에서 빼야 한다 (JSON은 주석 미지원).

권장: 백업 파일로 임시 교체.

```bash
cp ~/.claude/settings.json.bak.<timestamp> ~/.claude/settings.json
```

### 4.2 영구 제거 — jq

```bash
jq '.hooks.SessionStart |= map(select(.hooks[0].command | contains("/init-project") | not))' \
  ~/.claude/settings.json > ~/.claude/settings.json.tmp && \
  mv ~/.claude/settings.json.tmp ~/.claude/settings.json
```

### 4.3 영구 제거 — 수동

`hooks.SessionStart` 배열에서 command 문자열에 `/init-project`가 들어간 항목 삭제. 배열이 비면 `SessionStart` 키 자체 삭제 가능.

---

## 5. Windows 호환성

### 5.1 Git Bash / WSL (권장)

`settings-snippet.json` 의 hook command는 `bash -c '...'` 형태로 시작한다. Windows에서도 다음 환경에서 그대로 동작:

- **Git for Windows** 의 Git Bash (보통 PATH에 `bash.exe` 등록되어 있음)
- **WSL2** (Claude Code가 WSL 안에서 실행되는 경우)

→ 별도 작업 불필요. install.ps1이 `bash` 가용성을 확인하고 가용하면 그대로 머지.

### 5.2 순수 PowerShell 환경

Bash가 없거나 사용 안 하는 경우, 같은 디렉토리의 PowerShell 버전 hook 사용:

- `hooks/settings-snippet.ps.json` (PowerShell command 버전)

install.ps1이 환경 감지 후 자동으로 둘 중 하나 선택해 머지하는 게 권장 동작 (Task #8).

수동 선택 시: settings.json의 SessionStart 항목 command를 다음으로 교체:

```powershell
powershell -NoProfile -Command "if ((Test-Path .claude) -or (@('.git','package.json','Cargo.toml','pyproject.toml','go.mod','src','lib') | ? { Test-Path $_ })) { exit 0 }; Write-Host '🌱 빈 디렉토리네요. /init-project <name> 형식으로 새 프로젝트 셋업을 시작할 수 있어요.'; Write-Host '본문에 도메인·스택·UI·제약 등 컨텍스트를 같이 적어주시면 자동 파싱합니다.'; Write-Host ''; Write-Host '예:'; Write-Host '  /init-project myapp'; Write-Host '  B2B SaaS for inventory. Stack: Next.js + Supabase. UI: 웹+모바일.'"
```

(별첨 파일 `hooks/settings-snippet.ps.json` 으로도 제공)

### 5.3 인코딩

- `~/.claude/settings.json` 은 UTF-8 (BOM 없음) 권장
- PowerShell 5.1 의 기본 출력 인코딩이 UTF-16 LE 일 수 있음 → install.ps1 가 `$OutputEncoding = [System.Text.UTF8Encoding]::new()` 로 강제

---

## 6. 트러블슈팅

| 증상 | 원인 / 해결 |
|---|---|
| 빈 디렉토리에서 안내가 안 뜸 | `/hooks` 로 등록 확인. settings.json 문법 에러 시 hook 전체 무시됨 — `python3 -m json.tool ~/.claude/settings.json` 으로 검증 |
| 기존 프로젝트에서도 안내가 뜸 | 판정 신호 (`.git`, `package.json` 등) 가 정말 없는지 확인. `ls -la` 로 점파일 포함 확인 |
| 한글이 깨져서 출력 | 터미널 인코딩 UTF-8 확인. Windows 콘솔이면 `chcp 65001` |
| `bash: command not found` (Windows) | §5.2 의 PowerShell 버전으로 교체 |
| 매 세션마다 5초 지연 | hook timeout 은 5초지만 실제 실행은 ms 단위. 지연 있으면 `bash` 시작 자체가 느린 환경 — `timeout` 을 줄이거나 PS 버전 사용 |

---

## 7. 참고

- 공식 hook 문서: https://code.claude.com/docs/en/hooks
- spec §13 (init-project UX) — 빈 디렉토리 hook 의도
- 본 hook 은 *안내* 만 한다. `/init-project` 슬래시 커맨드 자체는 Task #5 산출물.
