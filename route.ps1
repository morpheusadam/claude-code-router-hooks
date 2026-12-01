# UserPromptSubmit hook: tags heavy prompts so the main (cheaper) model hands the hard part to a stronger-model subagent.
# Optional config: hooks.config.json next to this script (see hooks.config.example.json).
$ErrorActionPreference = 'SilentlyContinue'
[Console]::InputEncoding = [Text.Encoding]::UTF8
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$raw = [Console]::In.ReadToEnd()
$p = ''
try { $p = ($raw | ConvertFrom-Json).prompt } catch { exit 0 }
if (-not $p) { exit 0 }
$l = $p.ToLower()

# defaults, overridable from hooks.config.json
$heavy = @('audit','strategy','architecture','root cause','schema','budget','campaign','analytics','migration','refactor','security','compare','decision')
$minLen = 600
$strong = 'opus'
$cfgPath = Join-Path $PSScriptRoot 'hooks.config.json'
if (Test-Path $cfgPath) {
  try {
    $c = (Get-Content -LiteralPath $cfgPath -Raw -Encoding UTF8 | ConvertFrom-Json).router
    if ($c.heavy_keywords) { $heavy = @($c.heavy_keywords) }
    if ($c.min_prompt_length) { $minLen = [int]$c.min_prompt_length }
    if ($c.strong_model) { $strong = [string]$c.strong_model }
  } catch {}
}

if ($l -match '(^|\s)!opus\b') { Write-Output "ROUTER: user forced the strong model. Do the whole task via one Agent call with model `"$strong`" (effort high), passing full context; then relay the result."; exit 0 }
if ($l -match '(^|\s)!sonnet\b') { Write-Output 'ROUTER: user forced the main model. Do it yourself, no strong-model subagent.'; exit 0 }

$hit = $heavy | Where-Object { if ($_ -match '^[a-z ]+$') { $l -match ('\b' + $_ + 's?\b') } else { $l.Contains($_) } } | Select-Object -First 3
if ($hit -or $p.Length -gt $minLen) {
  Write-Output ("ROUTER: heavy prompt (" + (($hit -join ', ')) + "). Do lookups/mechanical steps yourself; hand the judgement/decision/writing core to ONE Agent call with model `"$strong`". Skip this if the task turns out trivial.")
}
exit 0
