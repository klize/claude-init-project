#!/usr/bin/env bash
# claude-init-project:v0.1 — installer for macOS / Linux
#
# 사용법:
#   ./install.sh              # copy 모드 (기본, 권장)
#   ./install.sh --link       # 심볼릭 링크 모드
#   ./install.sh --dry-run    # 실제 적용 없이 미리보기
#   ./install.sh --help       # 도움말
#
# 멱등성: 여러 번 실행해도 같은 결과. 자동 백업으로 복구 가능.

set -euo pipefail

# ──────────────────────────────────────────────────────────────────────────────
# 0. 색상·로깅
# ──────────────────────────────────────────────────────────────────────────────

if [ -t 1 ]; then
  C_RESET=$'\033[0m'; C_BOLD=$'\033[1m'; C_DIM=$'\033[2m'
  C_RED=$'\033[31m'; C_GREEN=$'\033[32m'; C_YELLOW=$'\033[33m'
  C_BLUE=$'\033[34m'; C_CYAN=$'\033[36m'
else
  C_RESET=""; C_BOLD=""; C_DIM=""; C_RED=""; C_GREEN=""; C_YELLOW=""; C_BLUE=""; C_CYAN=""
fi

info()  { printf "%s[info]%s %s\n"  "$C_CYAN"   "$C_RESET" "$*"; }
ok()    { printf "%s[ ok ]%s %s\n"  "$C_GREEN"  "$C_RESET" "$*"; }
warn()  { printf "%s[warn]%s %s\n"  "$C_YELLOW" "$C_RESET" "$*" >&2; }
err()   { printf "%s[err ]%s %s\n"  "$C_RED"    "$C_RESET" "$*" >&2; }
plan()  { printf "%s[plan]%s %s\n"  "$C_BLUE"   "$C_RESET" "$*"; }

# ──────────────────────────────────────────────────────────────────────────────
# 1. 인자 파싱
# ──────────────────────────────────────────────────────────────────────────────

MODE="copy"          # copy | link
DRY_RUN=0
SHOW_HELP=0

usage() {
  cat <<'EOF'
claude-init-project installer (macOS / Linux)

USAGE:
  ./install.sh [OPTIONS]

OPTIONS:
  --copy       파일을 ~/.claude/로 복사 (기본). 가장 안전·단순.
  --link       심볼릭 링크 생성. 저장소 git pull 후 즉시 반영.
  --dry-run    실제 적용 없이 무엇을 할지만 출력.
  -h, --help   이 도움말 출력.

WHAT IT DOES:
  - ~/.claude/agents/<role>.md 5개 + _pm-rules.md 설치
  - ~/.claude/commands/init-project.md 설치
  - ~/.claude/templates/{brief.md, result.md, project-skeleton/} 설치
  - ~/.claude/settings.json 의 hooks.SessionStart 에 우리 hook 머지
    (jq 필요. 없으면 수동 머지 가이드 출력 후 중단.)

SAFETY:
  - 머지/덮어쓰기 전 자동 백업: <file>.bak.<timestamp>
  - 멱등성: 여러 번 실행 OK
  - 우리 origin marker (claude-init-project:v0.1) 가 없는 사용자 작성 파일은
    .bak 후 덮어씀 (사용자 작업 보호)

EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --copy)    MODE="copy"; shift ;;
    --link)    MODE="link"; shift ;;
    --dry-run) DRY_RUN=1;   shift ;;
    -h|--help) SHOW_HELP=1; shift ;;
    *)
      err "알 수 없는 인자: $1"
      usage >&2
      exit 2
      ;;
  esac
done

if [ "$SHOW_HELP" -eq 1 ]; then
  usage
  exit 0
fi

# ──────────────────────────────────────────────────────────────────────────────
# 2. 경로 (스크립트 자기 위치 기준)
# ──────────────────────────────────────────────────────────────────────────────

# 스크립트의 실제 위치 (심링크 따라감)
resolve_self() {
  local source="${BASH_SOURCE[0]}"
  while [ -L "$source" ]; do
    local dir
    dir="$(cd -P "$(dirname "$source")" && pwd)"
    source="$(readlink "$source")"
    [[ "$source" != /* ]] && source="$dir/$source"
  done
  cd -P "$(dirname "$source")" && pwd
}

REPO_ROOT="$(resolve_self)"
TARGET_ROOT="${HOME}/.claude"
ORIGIN_MARKER="claude-init-project:v0.1"
TIMESTAMP="$(date +%Y%m%d-%H%M%S)"
MANIFEST="${TARGET_ROOT}/.claude-init-manifest"

# 소스 → 타겟 매핑 (디렉토리 단위)
SRC_AGENTS="${REPO_ROOT}/agents"
SRC_COMMANDS="${REPO_ROOT}/commands"
SRC_TEMPLATES="${REPO_ROOT}/templates"
SRC_DOCS="${REPO_ROOT}/docs"
SRC_HOOKS_JSON="${REPO_ROOT}/hooks/settings-snippet.json"

DST_AGENTS="${TARGET_ROOT}/agents"
DST_COMMANDS="${TARGET_ROOT}/commands"
DST_TEMPLATES="${TARGET_ROOT}/templates"
DST_DOCS="${TARGET_ROOT}/docs"
DST_SETTINGS="${TARGET_ROOT}/settings.json"

# manifest 의 경로 목록을 set 으로 미리 로드 (멱등 판정용)
declare -a MANIFEST_PATHS=()
if [ -f "$MANIFEST" ]; then
  while IFS= read -r line; do
    [ -n "$line" ] && MANIFEST_PATHS+=("$line")
  done < "$MANIFEST"
fi

# 새 manifest는 install 진행하면서 누적 후 마지막에 기록
declare -a NEW_MANIFEST=()

# is_in_manifest <path>
is_in_manifest() {
  local target="$1" p
  if [ "${#MANIFEST_PATHS[@]}" -eq 0 ]; then return 1; fi
  for p in "${MANIFEST_PATHS[@]}"; do
    [ "$p" = "$target" ] && return 0
  done
  return 1
}

# 소유권 판정: marker 또는 manifest 어느 쪽이든 yes 면 우리 것
is_ours() {
  local path="$1"
  if [ -f "$path" ] && grep -q "$ORIGIN_MARKER" "$path" 2>/dev/null; then
    return 0
  fi
  is_in_manifest "$path"
}

# ──────────────────────────────────────────────────────────────────────────────
# 3. 사전 점검
# ──────────────────────────────────────────────────────────────────────────────

check_prereqs() {
  local missing=0

  if [ ! -d "$SRC_AGENTS" ] || [ ! -d "$SRC_COMMANDS" ] || [ ! -d "$SRC_TEMPLATES" ] || [ ! -d "$SRC_DOCS" ] || [ ! -f "$SRC_HOOKS_JSON" ]; then
    err "저장소 구조가 예상과 다릅니다. (agents/, commands/, templates/, docs/, hooks/settings-snippet.json 확인)"
    err "REPO_ROOT=$REPO_ROOT"
    missing=1
  fi

  if ! command -v jq >/dev/null 2>&1; then
    warn "jq 가 PATH 에 없습니다. settings.json hook 머지에 필요합니다."
    warn "  macOS:  brew install jq"
    warn "  Debian: sudo apt-get install jq"
    warn "  Fedora: sudo dnf install jq"
    warn "수동 머지 가이드: docs/install-notes.md §2.2 또는 §2.3"
    missing=1
  fi

  if [ "$missing" -eq 1 ]; then
    exit 3
  fi
}

# ──────────────────────────────────────────────────────────────────────────────
# 4. 설치 계획 한 페이지 요약 (사용자 확인용)
# ──────────────────────────────────────────────────────────────────────────────

print_plan() {
  cat <<EOF

${C_BOLD}╔══════════════════════════════════════════════════════════════════╗${C_RESET}
${C_BOLD}║  claude-init-project v0.1 — 설치 계획                            ║${C_RESET}
${C_BOLD}╚══════════════════════════════════════════════════════════════════╝${C_RESET}

  소스 (저장소):  ${C_DIM}${REPO_ROOT}${C_RESET}
  대상 (사용자):  ${C_DIM}${TARGET_ROOT}${C_RESET}
  모드:           ${C_BOLD}${MODE}${C_RESET}$([ "$DRY_RUN" -eq 1 ] && echo " ${C_YELLOW}(dry-run)${C_RESET}")
  origin marker:  ${C_DIM}${ORIGIN_MARKER}${C_RESET}

  ${C_BOLD}설치 항목${C_RESET}
    [agents]    ${SRC_AGENTS#${REPO_ROOT}/}/        →  ${DST_AGENTS}/
    [commands]  ${SRC_COMMANDS#${REPO_ROOT}/}/      →  ${DST_COMMANDS}/
    [templates] ${SRC_TEMPLATES#${REPO_ROOT}/}/     →  ${DST_TEMPLATES}/
    [docs]      ${SRC_DOCS#${REPO_ROOT}/}/          →  ${DST_DOCS}/
    [hook]      hooks/settings-snippet.json  →  머지 to ${DST_SETTINGS}
                                                   (jq 사용, .bak.${TIMESTAMP} 자동 백업)

  ${C_BOLD}안전장치${C_RESET}
    • 우리 origin marker 가 있는 파일 → 멱등 덮어쓰기
    • marker 없는 사용자 작성 파일 → ${C_DIM}<file>.bak.${TIMESTAMP}${C_RESET} 후 덮어쓰기
    • settings.json 머지 전 ${C_DIM}${DST_SETTINGS}.bak.${TIMESTAMP}${C_RESET} 자동 백업
    • 기존 hook 항목과 중복 검출 → append 안 함

EOF

  if [ "$DRY_RUN" -eq 1 ]; then
    info "dry-run 모드 — 실제 변경 없음. 위 계획만 출력하고 종료합니다."
  fi
}

# ──────────────────────────────────────────────────────────────────────────────
# 5. 파일 install 헬퍼
# ──────────────────────────────────────────────────────────────────────────────

# install_one <src_file> <dst_file>
# - dry-run 시 plan 출력만
# - 우리 marker 있으면 그냥 덮어씀 (멱등)
# - 없으면 .bak.<ts> 후 덮어씀
# - mode=link 시 ln -sfn, mode=copy 시 cp
install_one() {
  local src="$1" dst="$2"
  local dst_dir
  dst_dir="$(dirname "$dst")"

  if [ "$DRY_RUN" -eq 1 ]; then
    if [ -e "$dst" ] || [ -L "$dst" ]; then
      if [ -L "$dst" ]; then
        plan "${MODE}: ${dst}  (기존 심링크 갈음)"
      elif is_ours "$dst"; then
        plan "${MODE}: ${dst}  (우리 산출물 — 그대로 덮어씀)"
      else
        plan "${MODE}: ${dst}  (사용자 파일 의심 — .bak.${TIMESTAMP} 후 덮어씀)"
      fi
    else
      plan "${MODE}: ${dst}  (신규)"
    fi
    NEW_MANIFEST+=("$dst")
    return 0
  fi

  mkdir -p "$dst_dir"

  if [ -e "$dst" ] || [ -L "$dst" ]; then
    # 심링크는 그냥 갈음 (덮어쓰기 안전)
    if [ -L "$dst" ]; then
      rm -f "$dst"
    elif [ -f "$dst" ]; then
      if is_ours "$dst"; then
        # 우리 산출물 → 백업 없이 갈음 (멱등)
        rm -f "$dst"
      else
        # 사용자 파일 의심 → 백업
        cp -p "$dst" "${dst}.bak.${TIMESTAMP}"
        warn "사용자 파일 백업: ${dst} → ${dst}.bak.${TIMESTAMP}"
        rm -f "$dst"
      fi
    elif [ -d "$dst" ]; then
      # 디렉토리 자리에 파일을 깔려는 비정상 케이스
      err "타겟 위치에 디렉토리가 존재: $dst — 수동 정리 필요"
      return 1
    fi
  fi

  case "$MODE" in
    copy) cp -p "$src" "$dst" ;;
    link) ln -sfn "$src" "$dst" ;;
  esac

  NEW_MANIFEST+=("$dst")
}

# install_dir_files <src_dir> <dst_dir> [glob]
# - src_dir 내 파일들을 dst_dir 로 install_one (재귀 X — agents/, commands/는 평면)
install_dir_files() {
  local src_dir="$1" dst_dir="$2" glob="${3:-*}"
  local f base
  for f in "$src_dir"/$glob; do
    [ -e "$f" ] || continue
    [ -f "$f" ] || continue
    base="$(basename "$f")"
    install_one "$f" "$dst_dir/$base"
  done
}

# install_tree <src_dir> <dst_dir>
# - 재귀 디렉토리 트리 통째 (templates/project-skeleton/ 용)
# - copy: cp -R, link: 디렉토리 링크 1개
install_tree() {
  local src="$1" dst="$2"

  if [ "$DRY_RUN" -eq 1 ]; then
    if [ -e "$dst" ] || [ -L "$dst" ]; then
      plan "${MODE}-tree: ${dst}  (기존 디렉토리/링크 갈음)"
    else
      plan "${MODE}-tree: ${dst}  (신규)"
    fi
    NEW_MANIFEST+=("$dst")
    return 0
  fi

  mkdir -p "$(dirname "$dst")"

  case "$MODE" in
    copy)
      # 트리 단위 sync. 기존 디렉토리가:
      # - 우리가 manifest 에 기록한 경로면 → 통째 갈음 (멱등)
      # - 그 외 (사용자 작성) → .bak.<ts> 후 갈음
      if [ -d "$dst" ] && [ ! -L "$dst" ]; then
        if is_in_manifest "$dst" || ! has_foreign_files_in_tree "$dst"; then
          rm -rf "$dst"
        else
          mv "$dst" "${dst}.bak.${TIMESTAMP}"
          warn "사용자 파일 의심 디렉토리 백업: $dst → ${dst}.bak.${TIMESTAMP}"
        fi
      elif [ -L "$dst" ]; then
        rm -f "$dst"
      elif [ -f "$dst" ]; then
        mv "$dst" "${dst}.bak.${TIMESTAMP}"
        warn "동명 파일 백업: $dst → ${dst}.bak.${TIMESTAMP}"
      fi
      cp -R "$src" "$dst"
      ;;
    link)
      if [ -e "$dst" ] || [ -L "$dst" ]; then
        if [ -L "$dst" ]; then
          rm -f "$dst"
        elif [ -d "$dst" ] && (is_in_manifest "$dst" || ! has_foreign_files_in_tree "$dst"); then
          rm -rf "$dst"
        elif [ -d "$dst" ]; then
          mv "$dst" "${dst}.bak.${TIMESTAMP}"
          warn "사용자 파일 의심 디렉토리 백업: $dst → ${dst}.bak.${TIMESTAMP}"
        else
          mv "$dst" "${dst}.bak.${TIMESTAMP}"
          warn "동명 파일 백업: $dst → ${dst}.bak.${TIMESTAMP}"
        fi
      fi
      ln -sfn "$src" "$dst"
      ;;
  esac

  NEW_MANIFEST+=("$dst")
}

# 디렉토리 안에 우리 marker 없는 .md 파일이 1개라도 있으면 yes
# (manifest fallback: 디렉토리 자체가 manifest 에 없을 때만 적용되므로
#  사용자가 직접 추가한 파일을 안전 보호)
has_foreign_files_in_tree() {
  local dir="$1"
  local f
  while IFS= read -r f; do
    [ -f "$f" ] || continue
    if ! grep -q "$ORIGIN_MARKER" "$f" 2>/dev/null; then
      return 0
    fi
  done < <(find "$dir" -type f -name '*.md' 2>/dev/null)
  return 1
}

# ──────────────────────────────────────────────────────────────────────────────
# 6. settings.json hook 머지
# ──────────────────────────────────────────────────────────────────────────────

# install_hook
# - jq 로 안전 머지
# - 식별 키: SessionStart hooks[*].command 안의 "/init-project" 문자열
#   (이미 같은 마커 가진 항목이 있으면 append 안 함 — 멱등)
install_hook() {
  if [ "$DRY_RUN" -eq 1 ]; then
    if [ -f "$DST_SETTINGS" ]; then
      if grep -q "/init-project" "$DST_SETTINGS" 2>/dev/null; then
        plan "hook: ${DST_SETTINGS}  (이미 등록됨 — skip)"
      else
        plan "hook: ${DST_SETTINGS}  (백업 후 SessionStart 배열에 append)"
      fi
    else
      plan "hook: ${DST_SETTINGS}  (신규 생성)"
    fi
    return 0
  fi

  mkdir -p "$(dirname "$DST_SETTINGS")"

  # 신규 생성
  if [ ! -f "$DST_SETTINGS" ]; then
    info "settings.json 없음 → 신규 생성"
    jq 'del(.["_comment_ko","_install_ko"])' "$SRC_HOOKS_JSON" > "$DST_SETTINGS"
    ok "생성: $DST_SETTINGS"
    return 0
  fi

  # 백업 (항상)
  cp -p "$DST_SETTINGS" "${DST_SETTINGS}.bak.${TIMESTAMP}"
  info "백업: ${DST_SETTINGS} → ${DST_SETTINGS}.bak.${TIMESTAMP}"

  # JSON 유효성 검증 (settings.json)
  if ! jq -e . "$DST_SETTINGS" >/dev/null 2>&1; then
    err "기존 settings.json 이 유효한 JSON 이 아닙니다 — 머지 중단."
    err "수동 수정 후 다시 실행하세요. 백업: ${DST_SETTINGS}.bak.${TIMESTAMP}"
    return 4
  fi

  # 멱등 검사: 이미 우리 hook 이 들어있으면 skip
  if jq -e '
      (.hooks.SessionStart // [])
      | map(.hooks // [])
      | flatten
      | map(.command // "")
      | any(contains("/init-project"))
    ' "$DST_SETTINGS" >/dev/null 2>&1; then
    ok "settings.json 에 우리 SessionStart hook 이 이미 등록됨 — skip (멱등)"
    return 0
  fi

  # 머지: SessionStart 배열에 우리 항목 append
  local tmp="${DST_SETTINGS}.tmp.${TIMESTAMP}"
  jq --slurpfile snip "$SRC_HOOKS_JSON" '
    .hooks //= {} |
    .hooks.SessionStart //= [] |
    .hooks.SessionStart += $snip[0].hooks.SessionStart
  ' "$DST_SETTINGS" > "$tmp"

  # 머지 후에도 유효 JSON 인지 검증
  if ! jq -e . "$tmp" >/dev/null 2>&1; then
    err "머지 결과가 유효 JSON 이 아님 — 롤백."
    rm -f "$tmp"
    return 5
  fi

  mv "$tmp" "$DST_SETTINGS"
  ok "머지: hooks.SessionStart 에 우리 항목 append"
}

# write_manifest — 다음 install 실행 시 우리 파일을 식별할 수 있게 경로 목록 기록.
# 이전 manifest 와 합쳐서 (NEW_MANIFEST + MANIFEST_PATHS) 중복 제거 후 기록.
write_manifest() {
  if [ "$DRY_RUN" -eq 1 ]; then return 0; fi
  mkdir -p "$(dirname "$MANIFEST")"
  {
    printf "# claude-init-project manifest — 다음 install 실행 시 사용. 직접 편집 금지.\n"
    printf "# generated: %s\n" "$TIMESTAMP"
    if [ "${#NEW_MANIFEST[@]}" -gt 0 ]; then
      printf "%s\n" "${NEW_MANIFEST[@]}"
    fi
    if [ "${#MANIFEST_PATHS[@]}" -gt 0 ]; then
      printf "%s\n" "${MANIFEST_PATHS[@]}"
    fi
  } | awk 'NF && !/^#/' | sort -u > "${MANIFEST}.tmp.${TIMESTAMP}"
  # 헤더 포함해 다시 쓰기
  {
    printf "# claude-init-project manifest — 다음 install 실행 시 사용. 직접 편집 금지.\n"
    printf "# generated: %s\n" "$TIMESTAMP"
    cat "${MANIFEST}.tmp.${TIMESTAMP}"
  } > "$MANIFEST"
  rm -f "${MANIFEST}.tmp.${TIMESTAMP}"
}

# ──────────────────────────────────────────────────────────────────────────────
# 7. 메인
# ──────────────────────────────────────────────────────────────────────────────

main() {
  check_prereqs
  print_plan

  if [ "$DRY_RUN" -eq 1 ]; then
    info "── dry-run 미리보기 ──"
    install_dir_files "$SRC_AGENTS"   "$DST_AGENTS"
    install_dir_files "$SRC_COMMANDS" "$DST_COMMANDS"
    # templates: 평면 파일 + project-skeleton/ 트리
    install_dir_files "$SRC_TEMPLATES" "$DST_TEMPLATES" "*.md"
    install_tree "$SRC_TEMPLATES/project-skeleton" "$DST_TEMPLATES/project-skeleton"
    install_dir_files "$SRC_DOCS"     "$DST_DOCS"     "*.md"
    install_hook
    info "── dry-run 끝. --dry-run 빼고 다시 실행하면 실제 적용됩니다."
    return 0
  fi

  info "설치 시작..."

  install_dir_files "$SRC_AGENTS"   "$DST_AGENTS"
  ok "agents/ 설치 완료 (${MODE})"

  install_dir_files "$SRC_COMMANDS" "$DST_COMMANDS"
  ok "commands/ 설치 완료 (${MODE})"

  install_dir_files "$SRC_TEMPLATES" "$DST_TEMPLATES" "*.md"
  install_tree "$SRC_TEMPLATES/project-skeleton" "$DST_TEMPLATES/project-skeleton"
  ok "templates/ 설치 완료 (${MODE})"

  install_dir_files "$SRC_DOCS"     "$DST_DOCS"     "*.md"
  ok "docs/ 설치 완료 (${MODE})"

  install_hook

  write_manifest

  cat <<EOF

${C_GREEN}${C_BOLD}✓ 설치 완료${C_RESET}

  다음 단계:
    1. 빈 디렉토리에서:
         mkdir myapp && cd myapp && claude
       세션 시작 시 SessionStart hook 이 /init-project 사용법을 안내합니다.

    2. 세션 안에서:
         > /init-project myapp
         > <도메인·스택·UI·MVP 자유 텍스트>

    3. 검증:
         claude → ${C_DIM}/hooks${C_RESET} 로 SessionStart 항목 확인

  롤백이 필요하면 백업 파일 사용:
    ${C_DIM}cp ${DST_SETTINGS}.bak.${TIMESTAMP} ${DST_SETTINGS}${C_RESET}

EOF
}

main "$@"
