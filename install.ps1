<#
.SYNOPSIS
  claude-init-project v0.1 — installer for Windows PowerShell.

.DESCRIPTION
  사용자의 ~/.claude/ 디렉토리에 agents·commands·templates 를 설치하고,
  ~/.claude/settings.json 의 hooks.SessionStart 에 안내 hook 을 머지한다.

  멱등성: 여러 번 실행해도 같은 결과.
  안전: 머지/덮어쓰기 전 자동 백업 (.bak.<timestamp>).

.PARAMETER Copy
  파일을 복사 (기본). 가장 안전·단순.

.PARAMETER Link
  심볼릭 링크 생성. Developer Mode 활성 또는 관리자 권한 필요.
  저장소 git pull 후 즉시 반영.

.PARAMETER DryRun
  실제 적용 없이 무엇을 할지만 출력.

.EXAMPLE
  .\install.ps1
  .\install.ps1 -Link
  .\install.ps1 -DryRun

.NOTES
  마커: claude-init-project:v0.1
  PS 환경 자동 감지 → Bash 가용하면 settings-snippet.json (기본),
  순수 PowerShell 환경이면 settings-snippet.ps.json 사용.
#>

# claude-init-project:v0.1

[CmdletBinding(DefaultParameterSetName = 'Copy')]
param(
    [Parameter(ParameterSetName = 'Copy')]
    [switch]$Copy,

    [Parameter(ParameterSetName = 'Link')]
    [switch]$Link,

    [switch]$DryRun,

    [switch]$Help
)

# ──────────────────────────────────────────────────────────────────────────────
# 0. 인코딩 강제 (한글 깨짐 방지)
# ──────────────────────────────────────────────────────────────────────────────

$OutputEncoding = [System.Text.UTF8Encoding]::new()
try {
    [Console]::OutputEncoding = [System.Text.UTF8Encoding]::new()
} catch {
    # 일부 호스트에선 변경 불가 — 무시
}

$ErrorActionPreference = 'Stop'

# ──────────────────────────────────────────────────────────────────────────────
# 1. 모드·로깅
# ──────────────────────────────────────────────────────────────────────────────

if ($Link) { $Mode = 'link' } else { $Mode = 'copy' }

function Show-Help {
    @"
claude-init-project installer (Windows PowerShell)

USAGE:
  .\install.ps1 [-Copy | -Link] [-DryRun] [-Help]

OPTIONS:
  -Copy        파일 복사 (기본). 가장 안전·단순.
  -Link        심볼릭 링크 생성 (Developer Mode 또는 관리자 권한 필요).
  -DryRun      실제 적용 없이 미리보기.
  -Help        이 도움말.

WHAT IT DOES:
  - `$HOME\.claude\agents\<role>.md 5개 + _pm-rules.md 설치
  - `$HOME\.claude\commands\init-project.md 설치
  - `$HOME\.claude\templates\{brief.md, result.md, project-skeleton\} 설치
  - `$HOME\.claude\settings.json 의 hooks.SessionStart 에 hook 머지
    (Bash 가용하면 settings-snippet.json, 아니면 settings-snippet.ps.json)

SAFETY:
  - 머지/덮어쓰기 전 자동 백업 (.bak.<timestamp>)
  - origin marker (claude-init-project:v0.1) 가 없는 사용자 파일은 .bak 후 덮어씀
  - 멱등성 — 여러 번 실행 OK

"@ | Write-Host
}

if ($Help) { Show-Help; exit 0 }

function Write-Info  ($msg) { Write-Host "[info] $msg" -ForegroundColor Cyan }
function Write-Ok    ($msg) { Write-Host "[ ok ] $msg" -ForegroundColor Green }
function Write-Warn2 ($msg) { Write-Host "[warn] $msg" -ForegroundColor Yellow }
function Write-Err   ($msg) { Write-Host "[err ] $msg" -ForegroundColor Red }
function Write-Plan  ($msg) { Write-Host "[plan] $msg" -ForegroundColor Blue }

# ──────────────────────────────────────────────────────────────────────────────
# 2. 경로 (스크립트 자기 위치 기준)
# ──────────────────────────────────────────────────────────────────────────────

$RepoRoot      = Split-Path -Parent $MyInvocation.MyCommand.Path
$TargetRoot    = Join-Path $HOME ".claude"
$OriginMarker  = "claude-init-project:v0.1"
$Timestamp     = Get-Date -Format "yyyyMMdd-HHmmss"
$ManifestPath  = Join-Path $TargetRoot ".claude-init-manifest"

$SrcAgents     = Join-Path $RepoRoot "agents"
$SrcCommands   = Join-Path $RepoRoot "commands"
$SrcTemplates  = Join-Path $RepoRoot "templates"
$SrcDocs       = Join-Path $RepoRoot "docs"
$SrcHookJson   = Join-Path $RepoRoot "hooks\settings-snippet.json"
$SrcHookPsJson = Join-Path $RepoRoot "hooks\settings-snippet.ps.json"

$DstAgents     = Join-Path $TargetRoot "agents"
$DstCommands   = Join-Path $TargetRoot "commands"
$DstTemplates  = Join-Path $TargetRoot "templates"
$DstDocs       = Join-Path $TargetRoot "docs"
$DstSettings   = Join-Path $TargetRoot "settings.json"

# manifest 의 경로 목록을 hashset 으로 미리 로드 (멱등 판정용)
$ManifestPaths = New-Object System.Collections.Generic.HashSet[string]
if (Test-Path $ManifestPath) {
    Get-Content -Path $ManifestPath -Encoding UTF8 |
        Where-Object { $_ -and -not $_.StartsWith('#') } |
        ForEach-Object { [void]$ManifestPaths.Add($_) }
}

# 새 manifest 누적용
$NewManifest = New-Object System.Collections.Generic.HashSet[string]

function Test-InManifest {
    param([string]$Path)
    return $ManifestPaths.Contains($Path)
}

function Test-IsOurs {
    param([string]$Path)
    if (Test-HasOriginMarker $Path) { return $true }
    return Test-InManifest $Path
}

# ──────────────────────────────────────────────────────────────────────────────
# 3. 환경 감지: Bash 가용 여부 → hook snippet 선택
# ──────────────────────────────────────────────────────────────────────────────

$BashAvailable = $null -ne (Get-Command bash -ErrorAction SilentlyContinue)

if ($BashAvailable -and (Test-Path $SrcHookJson)) {
    $HookSnippet = $SrcHookJson
    $HookFlavor  = "bash (settings-snippet.json)"
} elseif (Test-Path $SrcHookPsJson) {
    $HookSnippet = $SrcHookPsJson
    $HookFlavor  = "powershell (settings-snippet.ps.json)"
} else {
    $HookSnippet = $SrcHookJson  # fallback (존재 안 하면 이후 prereq 단계에서 에러)
    $HookFlavor  = "bash (fallback)"
}

# ──────────────────────────────────────────────────────────────────────────────
# 4. 사전 점검
# ──────────────────────────────────────────────────────────────────────────────

function Test-Prereqs {
    $missing = $false

    foreach ($p in @($SrcAgents, $SrcCommands, $SrcTemplates, $SrcDocs)) {
        if (-not (Test-Path $p)) {
            Write-Err "저장소 구조 이상 — 없음: $p"
            $missing = $true
        }
    }

    if (-not (Test-Path $HookSnippet)) {
        Write-Err "hook snippet 없음: $HookSnippet"
        $missing = $true
    }

    if ($Mode -eq 'link') {
        # 심링크 생성 권한 점검
        $canLink = Test-CanCreateSymlink
        if (-not $canLink) {
            Write-Err "심볼릭 링크 생성 권한이 없습니다."
            Write-Err "다음 중 하나가 필요합니다:"
            Write-Err "  1. Windows 설정 → 개발자용 → '개발자 모드' 켜기"
            Write-Err "  2. PowerShell 을 '관리자 권한으로 실행'"
            Write-Err "또는 -Copy 모드로 다시 실행하세요."
            $missing = $true
        }
    }

    if ($missing) {
        exit 3
    }
}

function Test-CanCreateSymlink {
    $probe = Join-Path $env:TEMP ("claude-init-symlink-probe-" + [guid]::NewGuid().ToString())
    $target = Join-Path $env:TEMP ("claude-init-symlink-target-" + [guid]::NewGuid().ToString())
    try {
        New-Item -ItemType File -Path $target -Force | Out-Null
        New-Item -ItemType SymbolicLink -Path $probe -Target $target -ErrorAction Stop | Out-Null
        return $true
    } catch {
        return $false
    } finally {
        if (Test-Path $probe)  { Remove-Item $probe  -Force -ErrorAction SilentlyContinue }
        if (Test-Path $target) { Remove-Item $target -Force -ErrorAction SilentlyContinue }
    }
}

# ──────────────────────────────────────────────────────────────────────────────
# 5. 설치 계획 한 페이지 요약
# ──────────────────────────────────────────────────────────────────────────────

function Show-Plan {
    $dryTag = if ($DryRun) { " (dry-run)" } else { "" }

    @"

╔══════════════════════════════════════════════════════════════════╗
║  claude-init-project v0.1 — 설치 계획 (Windows PowerShell)       ║
╚══════════════════════════════════════════════════════════════════╝

  소스 (저장소):  $RepoRoot
  대상 (사용자):  $TargetRoot
  모드:           $Mode$dryTag
  hook flavor:    $HookFlavor
  origin marker:  $OriginMarker

  설치 항목
    [agents]    agents\          ->  $DstAgents
    [commands]  commands\        ->  $DstCommands
    [templates] templates\       ->  $DstTemplates
    [docs]      docs\            ->  $DstDocs
    [hook]      $(Split-Path $HookSnippet -Leaf)
                                 ->  머지 to $DstSettings
                                    (.bak.$Timestamp 자동 백업)

  안전장치
    - 우리 origin marker 있는 파일 → 멱등 덮어쓰기
    - marker 없는 사용자 파일 → <file>.bak.$Timestamp 후 덮어쓰기
    - settings.json 머지 전 .bak.$Timestamp 자동 백업
    - 기존 hook 항목과 중복 검출 → append 안 함

"@ | Write-Host

    if ($DryRun) {
        Write-Info "dry-run 모드 — 실제 변경 없음."
    }
}

# ──────────────────────────────────────────────────────────────────────────────
# 6. 파일 install 헬퍼
# ──────────────────────────────────────────────────────────────────────────────

function Test-HasOriginMarker {
    param([string]$Path)
    if (-not (Test-Path $Path -PathType Leaf)) { return $false }
    try {
        $content = Get-Content -Path $Path -Raw -ErrorAction Stop
        return $content -match [regex]::Escape($OriginMarker)
    } catch {
        return $false
    }
}

function Test-TreeHasForeignFiles {
    param([string]$Dir)
    if (-not (Test-Path $Dir -PathType Container)) { return $false }
    $mdFiles = Get-ChildItem -Path $Dir -Recurse -Filter '*.md' -File -ErrorAction SilentlyContinue
    foreach ($f in $mdFiles) {
        if (-not (Test-HasOriginMarker $f.FullName)) {
            return $true
        }
    }
    return $false
}

function Install-OneFile {
    param(
        [string]$Src,
        [string]$Dst
    )

    if ($DryRun) {
        if (Test-Path $Dst) {
            $itemDry = Get-Item $Dst -Force
            if ($itemDry.LinkType) {
                Write-Plan ("{0}: {1}  (기존 심링크 갈음)" -f $Mode, $Dst)
            } elseif (Test-IsOurs $Dst) {
                Write-Plan ("{0}: {1}  (우리 산출물 — 그대로 덮어씀)" -f $Mode, $Dst)
            } else {
                Write-Plan ("{0}: {1}  (사용자 파일 의심 — .bak.{2} 후 덮어씀)" -f $Mode, $Dst, $Timestamp)
            }
        } else {
            Write-Plan ("{0}: {1}  (신규)" -f $Mode, $Dst)
        }
        [void]$NewManifest.Add($Dst)
        return
    }

    $dstDir = Split-Path -Parent $Dst
    if (-not (Test-Path $dstDir)) {
        New-Item -ItemType Directory -Path $dstDir -Force | Out-Null
    }

    if (Test-Path $Dst) {
        $item = Get-Item $Dst -Force
        $isLink = $item.LinkType -ne $null
        if ($isLink) {
            Remove-Item -Path $Dst -Force
        } elseif (Test-Path $Dst -PathType Leaf) {
            if (Test-IsOurs $Dst) {
                Remove-Item -Path $Dst -Force
            } else {
                $bak = "$Dst.bak.$Timestamp"
                Copy-Item -Path $Dst -Destination $bak -Force
                Write-Warn2 "사용자 파일 백업: $Dst -> $bak"
                Remove-Item -Path $Dst -Force
            }
        } elseif (Test-Path $Dst -PathType Container) {
            Write-Err "타겟 위치에 디렉토리 존재 (파일 자리): $Dst — 수동 정리 필요"
            return
        }
    }

    switch ($Mode) {
        'copy' { Copy-Item -Path $Src -Destination $Dst -Force }
        'link' { New-Item -ItemType SymbolicLink -Path $Dst -Target $Src -Force | Out-Null }
    }

    [void]$NewManifest.Add($Dst)
}

function Install-DirFiles {
    param(
        [string]$SrcDir,
        [string]$DstDir,
        [string]$Filter = '*'
    )

    if (-not (Test-Path $SrcDir)) { return }

    Get-ChildItem -Path $SrcDir -Filter $Filter -File | ForEach-Object {
        $dstFile = Join-Path $DstDir $_.Name
        Install-OneFile -Src $_.FullName -Dst $dstFile
    }
}

function Install-Tree {
    param(
        [string]$Src,
        [string]$Dst
    )

    if ($DryRun) {
        if (Test-Path $Dst) {
            Write-Plan ("{0}-tree: {1}  (기존 디렉토리/링크 갈음)" -f $Mode, $Dst)
        } else {
            Write-Plan ("{0}-tree: {1}  (신규)" -f $Mode, $Dst)
        }
        [void]$NewManifest.Add($Dst)
        return
    }

    $parent = Split-Path -Parent $Dst
    if (-not (Test-Path $parent)) {
        New-Item -ItemType Directory -Path $parent -Force | Out-Null
    }

    if (Test-Path $Dst) {
        $item = Get-Item $Dst -Force
        $isLink = $item.LinkType -ne $null
        if ($isLink) {
            Remove-Item -Path $Dst -Force
        } elseif ($item.PSIsContainer) {
            $isOurDir = (Test-InManifest $Dst) -or (-not (Test-TreeHasForeignFiles $Dst))
            if ($isOurDir) {
                Remove-Item -Path $Dst -Recurse -Force
            } else {
                $bak = "$Dst.bak.$Timestamp"
                Move-Item -Path $Dst -Destination $bak -Force
                Write-Warn2 "사용자 파일 의심 디렉토리 백업: $Dst -> $bak"
            }
        } else {
            $bak = "$Dst.bak.$Timestamp"
            Move-Item -Path $Dst -Destination $bak -Force
            Write-Warn2 "동명 파일 백업: $Dst -> $bak"
        }
    }

    switch ($Mode) {
        'copy' { Copy-Item -Path $Src -Destination $Dst -Recurse -Force }
        'link' { New-Item -ItemType SymbolicLink -Path $Dst -Target $Src -Force | Out-Null }
    }

    [void]$NewManifest.Add($Dst)
}

# ──────────────────────────────────────────────────────────────────────────────
# 7. settings.json hook 머지 (ConvertFrom-Json / ConvertTo-Json)
# ──────────────────────────────────────────────────────────────────────────────

function Install-Hook {
    if ($DryRun) {
        if (Test-Path $DstSettings) {
            $raw = Get-Content -Path $DstSettings -Raw -ErrorAction SilentlyContinue
            if ($raw -and $raw -match '/init-project') {
                Write-Plan "hook: $DstSettings  (이미 등록됨 — skip)"
            } else {
                Write-Plan "hook: $DstSettings  (백업 후 SessionStart 에 append)"
            }
        } else {
            Write-Plan "hook: $DstSettings  (신규 생성)"
        }
        return
    }

    $dstDir = Split-Path -Parent $DstSettings
    if (-not (Test-Path $dstDir)) {
        New-Item -ItemType Directory -Path $dstDir -Force | Out-Null
    }

    # snippet 로드 + 메타필드 제거
    try {
        $snippetRaw = Get-Content -Path $HookSnippet -Raw -Encoding UTF8
        $snippet = $snippetRaw | ConvertFrom-Json
    } catch {
        Write-Err "hook snippet 파싱 실패: $HookSnippet"
        Write-Err $_.Exception.Message
        exit 5
    }

    # 메타 코멘트 필드 제거 (있으면)
    foreach ($metaKey in @('_comment_ko', '_install_ko')) {
        if ($snippet.PSObject.Properties.Name -contains $metaKey) {
            $snippet.PSObject.Properties.Remove($metaKey)
        }
    }

    # 신규 생성
    if (-not (Test-Path $DstSettings)) {
        Write-Info "settings.json 없음 → 신규 생성"
        $snippet | ConvertTo-Json -Depth 100 |
            Set-Content -Path $DstSettings -Encoding UTF8 -NoNewline
        Write-Ok "생성: $DstSettings"
        return
    }

    # 백업 (항상)
    $bak = "$DstSettings.bak.$Timestamp"
    Copy-Item -Path $DstSettings -Destination $bak -Force
    Write-Info "백업: $DstSettings -> $bak"

    # 기존 settings 로드·검증
    try {
        $existingRaw = Get-Content -Path $DstSettings -Raw -Encoding UTF8
        $existing = $existingRaw | ConvertFrom-Json
    } catch {
        Write-Err "기존 settings.json 이 유효한 JSON 이 아닙니다 — 머지 중단."
        Write-Err "수동 수정 후 다시 실행하세요. 백업: $bak"
        exit 4
    }

    # 멱등 검사
    if ($existingRaw -match '/init-project') {
        Write-Ok "settings.json 에 우리 SessionStart hook 이 이미 등록됨 — skip (멱등)"
        return
    }

    # hooks 트리 보장
    if ($null -eq $existing.hooks) {
        $existing | Add-Member -MemberType NoteProperty -Name 'hooks' -Value ([pscustomobject]@{}) -Force
    }
    if ($null -eq $existing.hooks.SessionStart) {
        if ($existing.hooks -is [pscustomobject]) {
            $existing.hooks | Add-Member -MemberType NoteProperty -Name 'SessionStart' -Value @() -Force
        } else {
            $existing.hooks.SessionStart = @()
        }
    }

    # snippet 의 SessionStart 항목들을 append
    $newItems = @($snippet.hooks.SessionStart)
    $merged   = @($existing.hooks.SessionStart) + $newItems
    $existing.hooks.SessionStart = $merged

    # 직렬화 + 유효성 검증
    $jsonOut = $existing | ConvertTo-Json -Depth 100
    try {
        $null = $jsonOut | ConvertFrom-Json
    } catch {
        Write-Err "머지 결과가 유효 JSON 이 아님 — 롤백."
        Copy-Item -Path $bak -Destination $DstSettings -Force
        exit 5
    }

    Set-Content -Path $DstSettings -Value $jsonOut -Encoding UTF8 -NoNewline
    Write-Ok "머지: hooks.SessionStart 에 우리 항목 append"
}

function Write-Manifest {
    if ($DryRun) { return }
    $dir = Split-Path -Parent $ManifestPath
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }

    $combined = New-Object System.Collections.Generic.HashSet[string]
    foreach ($p in $NewManifest)   { [void]$combined.Add($p) }
    foreach ($p in $ManifestPaths) { [void]$combined.Add($p) }

    $sorted = @($combined) | Sort-Object

    $lines = @(
        "# claude-init-project manifest — 다음 install 실행 시 사용. 직접 편집 금지.",
        "# generated: $Timestamp"
    ) + $sorted

    Set-Content -Path $ManifestPath -Value $lines -Encoding UTF8
}

# ──────────────────────────────────────────────────────────────────────────────
# 8. 메인
# ──────────────────────────────────────────────────────────────────────────────

function Main {
    Test-Prereqs
    Show-Plan

    if ($DryRun) {
        Write-Info "── dry-run 미리보기 ──"
        Install-DirFiles -SrcDir $SrcAgents   -DstDir $DstAgents
        Install-DirFiles -SrcDir $SrcCommands -DstDir $DstCommands
        Install-DirFiles -SrcDir $SrcTemplates -DstDir $DstTemplates -Filter '*.md'
        Install-Tree    -Src (Join-Path $SrcTemplates "project-skeleton") `
                        -Dst (Join-Path $DstTemplates "project-skeleton")
        Install-DirFiles -SrcDir $SrcDocs     -DstDir $DstDocs     -Filter '*.md'
        Install-Hook
        Write-Info "── dry-run 끝. -DryRun 빼고 다시 실행하면 실제 적용됩니다."
        return
    }

    Write-Info "설치 시작..."

    Install-DirFiles -SrcDir $SrcAgents   -DstDir $DstAgents
    Write-Ok "agents/ 설치 완료 ($Mode)"

    Install-DirFiles -SrcDir $SrcCommands -DstDir $DstCommands
    Write-Ok "commands/ 설치 완료 ($Mode)"

    Install-DirFiles -SrcDir $SrcTemplates -DstDir $DstTemplates -Filter '*.md'
    Install-Tree    -Src (Join-Path $SrcTemplates "project-skeleton") `
                    -Dst (Join-Path $DstTemplates "project-skeleton")
    Write-Ok "templates/ 설치 완료 ($Mode)"

    Install-DirFiles -SrcDir $SrcDocs     -DstDir $DstDocs     -Filter '*.md'
    Write-Ok "docs/ 설치 완료 ($Mode)"

    Install-Hook

    Write-Manifest

    @"

✓ 설치 완료

  다음 단계:
    1. 빈 디렉토리에서:
         mkdir myapp; cd myapp; claude
       세션 시작 시 SessionStart hook 이 /init-project 사용법을 안내합니다.

    2. 세션 안에서:
         > /init-project myapp
         > <도메인·스택·UI·MVP 자유 텍스트>

    3. 검증:
         claude → /hooks 로 SessionStart 항목 확인

  롤백이 필요하면 백업 파일 사용:
    Copy-Item $DstSettings.bak.$Timestamp $DstSettings -Force

"@ | Write-Host -ForegroundColor Green
}

Main
