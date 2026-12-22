param(
    [string]$ProfileDir = "",
    [string]$InstallDir = "",
    [switch]$DeleteFiles
)

$ErrorActionPreference = "Stop"

function Fail([string]$message) {
    Write-Host ""
    Write-Host "错误：$message" -ForegroundColor Red
    exit 1
}

try {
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
                    Fail "找不到 DSH profile。请用 -ProfileDir 指定 DSH profile 目录。"
                }
            }
        }
    }

    $patchFile = Join-Path $ProfileDir "cordis.patch.yml"
    if (-not (Test-Path -LiteralPath $patchFile)) { Fail "找不到 $patchFile。" }

    $text = [System.IO.File]::ReadAllText($patchFile, [System.Text.Encoding]::UTF8)
    $markerPattern = '(?s)# >>> dsh-browser-mcp >>>.*?# <<< dsh-browser-mcp <<<'

    if (-not [regex]::IsMatch($text, $markerPattern)) {
        Write-Host "未找到由本安装脚本写入的 dsh-browser-mcp 配置；没有修改 DSH profile。" -ForegroundColor Yellow
        exit 0
    }

    $newText = [regex]::Replace($text, $markerPattern, "")
    $newText = $newText.TrimEnd() + "`r`n"
    $backup = $patchFile + ".bak-" + (Get-Date -Format "yyyyMMdd-HHmmss")
    Copy-Item -LiteralPath $patchFile -Destination $backup -Force
    [System.IO.File]::WriteAllText($patchFile, $newText, (New-Object System.Text.UTF8Encoding($false)))

    Write-Host ""
    Write-Host "已从 DSH profile 中移除 mcp-browser 配置。" -ForegroundColor Green
    Write-Host "配置备份：$backup"
    Write-Host "请重启 DeepSeek Harness 使配置生效。"

    if ($DeleteFiles) {
        if ([string]::IsNullOrWhiteSpace($InstallDir)) {
            $InstallDir = Join-Path $env:LOCALAPPDATA "dsh-browser-mcp"
        }
        $cli = Join-Path $InstallDir "mcp\node_modules\@playwright\mcp\cli.js"
        if (Test-Path -LiteralPath $cli) {
            Remove-Item -LiteralPath $InstallDir -Recurse -Force
            Write-Host "已删除安装目录和浏览器登录数据：$InstallDir" -ForegroundColor Yellow
        } else {
            Write-Host "安装目录不存在或不像本脚本的目录，未删除：$InstallDir" -ForegroundColor Yellow
        }
    } else {
        Write-Host "安装目录和浏览器登录数据仍然保留。"
        $shownDir = $InstallDir
        if ([string]::IsNullOrWhiteSpace($shownDir)) {
            $shownDir = Join-Path $env:LOCALAPPDATA "dsh-browser-mcp"
        }
        Write-Host "如需彻底删除，可用 -DeleteFiles 重新运行，或手动删除：$shownDir"
    }
    Write-Host ""
} catch {
    Write-Host ""
    Write-Host "卸载失败：$($_.Exception.Message)" -ForegroundColor Red
    exit 1
}
