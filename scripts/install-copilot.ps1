# Cài bộ iac-agent cho GitHub Copilot vào một dự án (repo) của bạn, bản cho Windows PowerShell.
#
#   powershell -ExecutionPolicy Bypass -File scripts\install-copilot.ps1 C:\code\du-an
#
# Chép copilot\.github\{agents,skills,hooks,instructions} vào <du-an>\.github\. Chỉ ghi đè các file của
# iac-agent (cùng tên), không xóa file khác trong .github\ của bạn, không đụng .claude\ hay CLAUDE.md.
param([Parameter(Mandatory = $true)][string]$Target)
$ErrorActionPreference = 'Stop'

$repoRoot = Split-Path -Parent $PSScriptRoot
$src = Join-Path $repoRoot 'copilot\.github'
$Target = (Resolve-Path $Target).Path

if (-not (Test-Path (Join-Path $src 'agents'))) {
    throw "Không thấy $src\agents. Chạy: python scripts/build-copilot.py"
}
if ($Target.TrimEnd('\') -eq $repoRoot.TrimEnd('\')) {
    throw 'Hãy cài vào dự án hạ tầng của bạn, không phải vào chính repo IaC-agent.'
}

foreach ($sub in 'agents', 'skills', 'hooks', 'instructions') {
    $dest = Join-Path $Target ".github\$sub"
    New-Item -ItemType Directory -Force -Path $dest | Out-Null
    Copy-Item -Path (Join-Path $src "$sub\*") -Destination $dest -Recurse -Force
}

$agents = (Get-ChildItem (Join-Path $Target '.github\agents') -Filter '*.agent.md').Count
$skills = (Get-ChildItem (Join-Path $src 'skills') -Directory).Count
Write-Output "Agent:       $agents file trong .github\agents\"
Write-Output "Skill:       $skills thư mục trong .github\skills\ (gồm workflow /iac-...)"
Write-Output 'Hook:        .github\hooks\iac-guard.json (chặn apply/destroy/delete...)'
Write-Output 'Instruction: .github\instructions\iac-agent.instructions.md'
Write-Output "Xong. Mở dự án trong VS Code (Copilot Chat, chế độ Agent) hoặc chạy 'copilot' trong thư mục dự án."
