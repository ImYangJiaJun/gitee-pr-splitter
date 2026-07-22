param(
  [Parameter(Mandatory = $true, Position = 0)]
  [ValidateSet("inventory", "get-pr", "pr-commits", "create-pr", "close-pr")]
  [string]$Command,

  [string]$Workspace = "D:\Code\PR\a-usic",
  [string]$Branch,
  [string]$Base,
  [string]$Title,
  [string]$Body,
  [string]$BodyFile,
  [int]$Number,
  [string]$Reason
)

$ErrorActionPreference = "Stop"

function Read-Config {
  param([string]$WorkspacePath)

  $configPath = Join-Path $WorkspacePath ".pr-work\config.json"
  if (!(Test-Path -LiteralPath $configPath)) {
    throw "Missing config: $configPath"
  }

  $config = Get-Content -LiteralPath $configPath -Raw -Encoding UTF8 | ConvertFrom-Json
  if ([string]::IsNullOrWhiteSpace($config.accessToken)) {
    throw "Missing accessToken in $configPath"
  }
  if ([string]::IsNullOrWhiteSpace($config.owner) -or [string]::IsNullOrWhiteSpace($config.repo)) {
    throw "Missing owner/repo in $configPath"
  }

  return $config
}

function New-RunDirectory {
  param([string]$WorkspacePath)

  $runId = Get-Date -Format "yyyyMMdd-HHmmss"
  $runDir = Join-Path $WorkspacePath ".pr-work\runs\$runId"
  New-Item -ItemType Directory -Force -Path $runDir | Out-Null
  return $runDir
}

function Add-LedgerRecord {
  param(
    [string]$WorkspacePath,
    [object]$Record
  )

  $ledgerPath = Join-Path $WorkspacePath ".pr-work\prs.jsonl"
  New-Item -ItemType File -Force -Path $ledgerPath | Out-Null
  $Record | ConvertTo-Json -Compress -Depth 10 | Add-Content -LiteralPath $ledgerPath -Encoding UTF8
}

function Invoke-Gitee {
  param(
    [object]$Config,
    [string]$Method,
    [string]$Path,
    [hashtable]$Body = $null,
    [hashtable]$Query = $null
  )

  $apiBase = if ($Config.apiBase) { $Config.apiBase.TrimEnd("/") } else { "https://gitee.com/api/v5" }
  $uri = "$apiBase$Path"

  if ($Query) {
    $queryText = ($Query.GetEnumerator() | ForEach-Object {
      "{0}={1}" -f [uri]::EscapeDataString([string]$_.Key), [uri]::EscapeDataString([string]$_.Value)
    }) -join "&"
    if ($queryText) {
      $uri = "$uri`?$queryText"
    }
  }

  if ($Body) {
    $jsonBody = $Body | ConvertTo-Json -Depth 20
    return Invoke-RestMethod -Method $Method -Uri $uri -ContentType "application/json;charset=UTF-8" -Body $jsonBody
  }

  return Invoke-RestMethod -Method $Method -Uri $uri
}

$config = Read-Config -WorkspacePath $Workspace
$owner = [uri]::EscapeDataString([string]$config.owner)
$repo = [uri]::EscapeDataString([string]$config.repo)
$baseBranch = if ($config.baseBranch) { [string]$config.baseBranch } else { "main" }
$resolvedBase = if ([string]::IsNullOrWhiteSpace($Base)) { $baseBranch } else { $Base }

switch ($Command) {
  "inventory" {
    $runDir = New-RunDirectory -WorkspacePath $Workspace
    $query = @{
      access_token = [string]$config.accessToken
      state = "open"
      page = "1"
      per_page = "100"
    }
    if (![string]::IsNullOrWhiteSpace($Base)) {
      $query.base = $resolvedBase
    }
    $result = Invoke-Gitee -Config $config -Method "Get" -Path "/repos/$owner/$repo/pulls" -Query $query

    $outPath = Join-Path $runDir "01-pr-inventory.json"
    $result | ConvertTo-Json -Depth 30 | Set-Content -LiteralPath $outPath -Encoding UTF8
    [pscustomobject]@{
      command = "inventory"
      output = $outPath
      count = @($result).Count
      base = if ([string]::IsNullOrWhiteSpace($Base)) { "<all-open-prs>" } else { $resolvedBase }
    } | ConvertTo-Json -Depth 5
  }

  "get-pr" {
    if ($Number -le 0) { throw "get-pr requires -Number" }

    $result = Invoke-Gitee -Config $config -Method "Get" -Path "/repos/$owner/$repo/pulls/$Number" -Query @{
      access_token = [string]$config.accessToken
    }

    $result | ConvertTo-Json -Depth 30
  }

  "pr-commits" {
    if ($Number -le 0) { throw "pr-commits requires -Number" }

    $result = Invoke-Gitee -Config $config -Method "Get" -Path "/repos/$owner/$repo/pulls/$Number/commits" -Query @{
      access_token = [string]$config.accessToken
    }

    $result | ConvertTo-Json -Depth 30
  }

  "create-pr" {
    if ([string]::IsNullOrWhiteSpace($Branch)) { throw "create-pr requires -Branch" }
    if ($Branch -notmatch '^(feat|fix)\/[a-z0-9][a-z0-9._-]*$') {
      throw "create-pr requires -Branch to match feat/<slug> or fix/<slug>; do not use codex/ or opencode/ prefixes."
    }
    if ([string]::IsNullOrWhiteSpace($resolvedBase)) { throw "create-pr requires a resolved base branch" }
    if ([string]::IsNullOrWhiteSpace($Title)) { throw "create-pr requires -Title" }
    if ($BodyFile) {
      $Body = Get-Content -LiteralPath $BodyFile -Raw -Encoding UTF8
    }
    if ($null -eq $Body) { $Body = "" }

    $result = Invoke-Gitee -Config $config -Method "Post" -Path "/repos/$owner/$repo/pulls" -Body @{
      access_token = [string]$config.accessToken
      title = $Title
      head = $Branch
      base = $resolvedBase
      body = $Body
      prune_source_branch = $false
    }

    $record = [pscustomobject]@{
      time = (Get-Date).ToString("o")
      action = "created"
      owner = [string]$config.owner
      repo = [string]$config.repo
      base = $resolvedBase
      branch = $Branch
      title = $Title
      prNumber = $result.number
      url = $result.html_url
    }
    Add-LedgerRecord -WorkspacePath $Workspace -Record $record
    $record | ConvertTo-Json -Depth 10
  }

  "close-pr" {
    if ($Number -le 0) { throw "close-pr requires -Number" }
    if ([string]::IsNullOrWhiteSpace($Reason)) { throw "close-pr requires -Reason" }

    $result = Invoke-Gitee -Config $config -Method "Patch" -Path "/repos/$owner/$repo/pulls/$Number" -Body @{
      access_token = [string]$config.accessToken
      state = "closed"
    }

    $record = [pscustomobject]@{
      time = (Get-Date).ToString("o")
      action = "closed"
      prNumber = $Number
      url = $result.html_url
      reason = $Reason
    }
    Add-LedgerRecord -WorkspacePath $Workspace -Record $record
    $record | ConvertTo-Json -Depth 10
  }
}
