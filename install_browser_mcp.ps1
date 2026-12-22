param(
    [string]$ProfileDir = "",
    [string]$InstallDir = ""
)

$ErrorActionPreference = "Stop"

function Fail([string]$message) {
    Write-Host ""
    Write-Host "错误：$message" -ForegroundColor Red
    exit 1
}

function Quote-Yaml([string]$s) {
    return "'" + ($s -replace "'", "''") + "'"
}

try {
    $scriptDir = $PSScriptRoot
    $payload = Join-Path $scriptDir "payload"
    $nodeSrc = Join-Path $payload "node.exe"
    $mcpSrc = Join-Path $payload "mcp"
    $cliSrc = Join-Path $mcpSrc "node_modules\@playwright\mcp\cli.js"

    if (-not (Test-Path -LiteralPath $nodeSrc)) { Fail "部署包缺少 payload\node.exe。" }
    if (-not (Test-Path -LiteralPath $cliSrc)) { Fail "部署包缺少 payload\mcp\node_modules\@playwright\mcp\cli.js。" }

    # ---------- 定位 DSH profile ----------
    if ([string]::IsNullOrWhiteSpace($ProfileDir)) {
        if ($env:DSH_PROFILE_DIR) {
            $candidatePatch = Join-Path $env:DSH_PROFILE_DIR "cordis.patch.yml"
            if (Test-Path -LiteralPath $candidatePatch) { $ProfileDir = $env:DSH_PROFILE_DIR }
        }
        if ([string]::IsNullOrWhiteSpace($ProfileDir)) {
            $profilesRoot = Join-Path $env:USERPROFILE ".dsh\profiles"
            $desktop = Join-Path $profilesRoot "desktop"
            if (Test-Path -LiteralPath (Join-Path $desktop "cordis.patch.yml")) {
                $ProfileDir = $desktop
            } else {
                $candidates = @()
                if (Test-Path -LiteralPath $profilesRoot) {
                    $candidates = @(Get-ChildItem -LiteralPath $profilesRoot -Directory -ErrorAction SilentlyContinue |
                        Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName "cordis.patch.yml") })
                }
                if ($candidates.Count -eq 1) {
                    $ProfileDir = $candidates[0].FullName
                } else {
                    Fail "找不到 DSH profile。请先启动一次 DeepSeek Harness（DSH），或手动运行：`n  powershell -ExecutionPolicy Bypass -File install_browser_mcp.ps1 -ProfileDir `"<你的DSH profile目录>`""
                }
            }
        }
    }

    if (-not (Test-Path -LiteralPath $ProfileDir)) { Fail "DSH profile 目录不存在：$ProfileDir" }
    $patchFile = Join-Path $ProfileDir "cordis.patch.yml"
    if (-not (Test-Path -LiteralPath $patchFile)) { Fail "找不到 $patchFile。请先启动一次 DeepSeek Harness，让它生成 profile 文件。" }

    # ---------- 安装文件到固定目录 ----------
    if ([string]::IsNullOrWhiteSpace($InstallDir)) {
        $InstallDir = Join-Path $env:LOCALAPPDATA "dsh-browser-mcp"
    }
    New-Item -ItemType Directory -Force -Path $InstallDir | Out-Null

    $nodeDst = Join-Path $InstallDir "node.exe"
    $mcpDst = Join-Path $InstallDir "mcp"
    $browserProfile = Join-Path $InstallDir "browser-profile"

    Copy-Item -LiteralPath $nodeSrc -Destination $nodeDst -Force
    if (Test-Path -LiteralPath $mcpDst) {
        Copy-Item -Path (Join-Path $mcpSrc "*") -Destination $mcpDst -Recurse -Force
    } else {
        Copy-Item -LiteralPath $mcpSrc -Destination $mcpDst -Recurse -Force
    }
    New-Item -ItemType Directory -Force -Path $browserProfile | Out-Null

    $cliDst = Join-Path $mcpDst "node_modules\@playwright\mcp\cli.js"
    if (-not (Test-Path -LiteralPath $cliDst)) { Fail "复制后找不到 $cliDst。" }

    # ---------- 选择浏览器 ----------
    $chrome = @()
    if ($env:LOCALAPPDATA) { $chrome += (Join-Path $env:LOCALAPPDATA "Google\Chrome\Application\chrome.exe") }
    if ($env:ProgramFiles) { $chrome += (Join-Path $env:ProgramFiles "Google\Chrome\Application\chrome.exe") }
    if (${env:ProgramFiles(x86)}) { $chrome += (Join-Path ${env:ProgramFiles(x86)} "Google\Chrome\Application\chrome.exe") }

    $edge = @()
    if ($env:ProgramFiles) { $edge += (Join-Path $env:ProgramFiles "Microsoft\Edge\Application\msedge.exe") }
    if (${env:ProgramFiles(x86)}) { $edge += (Join-Path ${env:ProgramFiles(x86)} "Microsoft\Edge\Application\msedge.exe") }
    if ($env:LOCALAPPDATA) { $edge += (Join-Path $env:LOCALAPPDATA "Microsoft\Edge\Application\msedge.exe") }

    $browserName = $null
    $browserPath = $null
    foreach ($p in $chrome) {
        if (Test-Path -LiteralPath $p) { $browserName = "chrome"; $browserPath = $p; break }
    }
    if (-not $browserName) {
        foreach ($p in $edge) {
            if (Test-Path -LiteralPath $p) { $browserName = "msedge"; $browserPath = $p; break }
        }
    }
    if (-not $browserName) {
        Fail "未检测到 Google Chrome 或 Microsoft Edge。请先安装 Chrome（推荐）后重试。"
    }

    # ---------- 检查 Node 与 Playwright MCP 是否可运行 ----------
    try {
        $mcpVersion = & $nodeDst $cliDst --version 2>&1
        if ($LASTEXITCODE -ne 0) { Fail "Playwright MCP 启动检查失败：$mcpVersion" }
    } catch {
        Fail "无法执行 Node/Playwright MCP：$($_.Exception.Message)"
    }

    # ---------- 写入 DSH 配置 ----------
    $qNode = Quote-Yaml $nodeDst
    $qCli = Quote-Yaml $cliDst
    $qBrowser = Quote-Yaml $browserName
    $qProfile = Quote-Yaml $browserProfile
    $qCwd = Quote-Yaml $mcpDst

    $configBlock = @"
# >>> dsh-browser-mcp >>>
- insert:
    - id: mcp-browser
      name: '@deepseek-ai/dsh-mcp-client'
      config:
        serverName: browser
        transport: stdio
        command: $qNode
        args:
          - $qCli
          - '--browser'
          - $qBrowser
          - '--user-data-dir'
          - $qProfile
        cwd: $qCwd
        env: {}
        toolCallTimeoutMs: 120000
        failOnStartupError: false
# <<< dsh-browser-mcp <<<
"@

    $text = [System.IO.File]::ReadAllText($patchFile, [System.Text.Encoding]::UTF8)
    $markerPattern = '(?s)# >>> dsh-browser-mcp >>>.*?# <<< dsh-browser-mcp <<<'
    $uncommented = [regex]::Replace($text, '(?m)^\s*#.*$', '')
    $hasExistingEntry = $uncommented -match '(?m)^\s*-\s*id:\s*mcp-browser\s*$'

    if ([regex]::IsMatch($text, $markerPattern)) {
        $newText = [regex]::Replace($text, $markerPattern, [System.Text.RegularExpressions.MatchEvaluator] { param($m) $configBlock })
    } elseif ($hasExistingEntry) {
        Fail "这个 DSH profile 里已经存在 id 为 mcp-browser 的配置（不是本脚本写入的）。为避免重复，请在关闭 DSH 后手动删除旧条目，或换一个干净的 DSH profile，再重新运行本脚本。"
    } else {
        $trimmed = $uncommented.Trim()
        if ($trimmed -eq "[]") {
            $text = [regex]::Replace($text, '(?m)^\s*\[\]\s*$', '')
        }
        $newText = $text.TrimEnd() + "`r`n`r`n" + $configBlock + "`r`n"
    }

    $backup = $patchFile + ".bak-" + (Get-Date -Format "yyyyMMdd-HHmmss")
    Copy-Item -LiteralPath $patchFile -Destination $backup -Force
    [System.IO.File]::WriteAllText($patchFile, $newText, (New-Object System.Text.UTF8Encoding($false)))

    Write-Host ""
    Write-Host "安装完成。" -ForegroundColor Green
    Write-Host "DSH profile    : $ProfileDir"
    Write-Host "配置备份       : $backup"
    Write-Host "安装目录       : $InstallDir"
    Write-Host "浏览器         : $browserName  ($browserPath)"
    Write-Host "登录数据目录   : $browserProfile"
    Write-Host "Playwright MCP : $mcpVersion"
    Write-Host ""
    Write-Host "下一步：" -ForegroundColor Yellow
    Write-Host "1. 完全退出并重新打开 DeepSeek Harness（让新的 MCP 配置生效）。"
    Write-Host "2. 在 DSH 中让助手打开 https://i.chaoxing.com 。"
    Write-Host "3. 第一次使用会弹出浏览器窗口，请用你自己的学习通账号扫码或登录。"
    Write-Host "4. 之后登录状态会保存在上面的“登录数据目录”，不要在公开场合分享这个目录。"
    Write-Host ""
} catch {
    Write-Host ""
    Write-Host "安装失败：$($_.Exception.Message)" -ForegroundColor Red
    exit 1
}
