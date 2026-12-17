# iac-guard: GitHub Copilot preToolUse hook that keeps iac-agent at L1 (plan only). Windows edition.
#
# Same logic as iac-guard.sh: read the tool call (JSON) from stdin; if it runs a shell command that starts
# with a prefix from iac-guard-deny.txt (generated from templates/settings.json), print a "deny" decision.
# Otherwise print "{}" (no decision). Works with Windows PowerShell 5.1 and PowerShell 7.
# Safety net only: read-only cloud credentials are the real protection.
$ErrorActionPreference = 'Stop'

function Deny([string]$what) {
    $reason = "iac-agent is plan-only (L1): ``$what`` changes infrastructure. Put the command in commands_for_human for a person to run."
    [Console]::Out.WriteLine((@{ permissionDecision = 'deny'; permissionDecisionReason = $reason } | ConvertTo-Json -Compress))
    exit 0
}

$raw = [Console]::In.ReadToEnd()
$denyFile = Join-Path $PSScriptRoot 'iac-guard-deny.txt'
if (-not (Test-Path $denyFile)) { Deny 'any shell command (iac-guard-deny.txt not found)' }

# Tool name: Copilot format uses toolName, the VS Code compatible format uses tool_name.
$tool = ''
$m = [regex]::Match($raw, '"(toolName|tool_name)"\s*:\s*"([^"]*)"')
if ($m.Success) { $tool = $m.Groups[2].Value.ToLowerInvariant() }

# Only shell-like tools run commands. An unknown payload without a tool name is checked too.
if ($tool -ne '' -and $tool -notmatch 'bash|shell|powershell|terminal|execute|exec|command') {
    [Console]::Out.WriteLine('{}')
    exit 0
}

# Normalise: lower case, JSON escapes to spaces, collapse whitespace.
$text = $raw.ToLowerInvariant()
$text = [regex]::Replace($text, '\\[nrt]', ' ')
$text = $text.Replace('\\', ' ').Replace('\"', ' ')
$text = [regex]::Replace($text, '\s+', ' ')

# Between words, allow global flags such as "terraform -chdir=infra apply" or "kubectl -n prod delete".
$gap = '(\s+-\S+(\s+[^-\s]\S*)?)*\s+'

foreach ($line in Get-Content -LiteralPath $denyFile) {
    $line = $line.Trim()
    if ($line -eq '' -or $line.StartsWith('#')) { continue }
    $words = $line.ToLowerInvariant() -split '\s+'
    $pattern = '(^|[^a-z0-9_-])' + [regex]::Escape($words[0]) + '(\.exe)?'
    foreach ($w in ($words | Select-Object -Skip 1)) { $pattern += $gap + [regex]::Escape($w) }
    $pattern += '([^a-z0-9_-]|$)'
    if ([regex]::IsMatch($text, $pattern)) { Deny $line }
}

[Console]::Out.WriteLine('{}')
exit 0
