# UserPromptSubmit hook: measures current context size from the transcript and tells Claude when to offer a handoff prompt.
# Optional config: hooks.config.json next to this script (see hooks.config.example.json).
$ErrorActionPreference = 'SilentlyContinue'
[Console]::InputEncoding = [Text.Encoding]::UTF8
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$raw = [Console]::In.ReadToEnd()
try { $j = $raw | ConvertFrom-Json } catch { exit 0 }
$p = [string]$j.prompt
$t = [string]$j.transcript_path

if ($p -match '(^|\s)!handoff\b') {
  Write-Output 'CONTEXT: user asked for a handoff (!handoff). Finish nothing new; follow the session-handoff rule from your CLAUDE.md now (write a self-contained prompt for a fresh session).'
  exit 0
}
if (-not $t -or -not (Test-Path $t)) { exit 0 }

$tok = 0
$lines = Get-Content -LiteralPath $t -Tail 400 -Encoding UTF8
for ($i = $lines.Count - 1; $i -ge 0; $i--) {
  if ($lines[$i] -notmatch '"usage"') { continue }
  try { $u = ($lines[$i] | ConvertFrom-Json).message.usage } catch { continue }
  if ($u) {
    $tok = [int]$u.input_tokens + [int]$u.cache_read_input_tokens + [int]$u.cache_creation_input_tokens
    if ($tok -gt 0) { break }
  }
}

$warn = 150000
$cfgPath = Join-Path $PSScriptRoot 'hooks.config.json'
if (Test-Path $cfgPath) {
  try { $c = (Get-Content -LiteralPath $cfgPath -Raw -Encoding UTF8 | ConvertFrom-Json).context_watch; if ($c.warn_tokens) { $warn = [int]$c.warn_tokens } } catch {}
}
if ($tok -ge $warn) {
  $k = [math]::Round($tok / 1000)
  Write-Output ("CONTEXT: about ${k}k tokens in context (heavy). Do NOT start a new big task in this session. Finish the current task; then, if more work remains or the user wants to continue, follow the session-handoff rule from your CLAUDE.md (save + print a prompt for the next session).")
}
exit 0
