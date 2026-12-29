#Requires -Version 5.1
# Project-local GitHub checks and delivery. No saved tokens or background watchers.
[CmdletBinding()]
param(
    [Parameter(Position=0)]
    [ValidateSet('Check','Sync','Publish')]
    [string]$Task = 'Check',
    [Parameter(Position=1)]
    [string]$Message
)
$ErrorActionPreference = 'Stop'
function Invoke-ProjectGit {
    & git -c core.quotepath=false @args
    if ($LASTEXITCODE -ne 0) { throw "Git failed: $($args[0]) ($LASTEXITCODE)" }
}

Push-Location (Split-Path -Parent $PSScriptRoot)
try {
    $repo = 'MCCY0001/fourfold-tactics'
    $allowed = @("https://github.com/$repo.git", "https://github.com/$repo", "git@github.com:$repo.git")
    $pushUrls = @(Invoke-ProjectGit remote get-url --push --all origin)
    if ($pushUrls.Count -ne 1 -or $pushUrls[0] -notin $allowed -or
        (Invoke-ProjectGit remote get-url origin) -notin $allowed) { throw 'Unexpected GitHub remote.' }
    if ((Invoke-ProjectGit branch --show-current) -ne 'main') { throw 'Expected main.' }
    $local = Invoke-ProjectGit rev-parse HEAD
    $upstream = Invoke-ProjectGit rev-parse --abbrev-ref --symbolic-full-name '@{upstream}'
    if ($upstream -ne 'origin/main') { throw 'Expected origin/main as upstream.' }
    Write-Host "$repo main $local -> $upstream"
    if ($Task -eq 'Check') {
        Invoke-ProjectGit status --short --branch
        return
    }
    Invoke-ProjectGit fetch --no-tags origin main
    $remote = Invoke-ProjectGit rev-parse FETCH_HEAD
    if ($Task -eq 'Sync') {
        if ($remote -ne $local) {
            # Only acknowledge a connector upload already present byte-for-byte.
            # Never discard a local commit, staged change or working file.
            Invoke-ProjectGit merge-base --is-ancestor HEAD $remote
            Invoke-ProjectGit diff --cached --quiet HEAD --
            $paths = @(Invoke-ProjectGit diff --no-renames --name-only HEAD $remote --)
            foreach ($file in $paths) {
                $expected = Invoke-ProjectGit ls-tree $remote -- ":(literal)$file"
                if (-not $expected) {
                    if (Test-Path -LiteralPath $file) { throw "Remote deletion conflicts with $file" }
                } elseif ($expected -notmatch '^100644 blob ([0-9a-f]+)\s' -or
                          -not (Test-Path -LiteralPath $file -PathType Leaf) -or
                          (Invoke-ProjectGit hash-object -- $file) -ne $Matches[1]) {
                    throw "Local content differs: $file. Review before syncing."
                }
            }
            # Advance only the verified paths and let Git perform the fast-forward.
            if ($paths.Count) { Invoke-ProjectGit --literal-pathspecs add -- @paths }
            Invoke-ProjectGit merge --ff-only $remote
        }
        Invoke-ProjectGit config --local push.default simple
        Write-Host "Synced $remote"
        return
    }
    if ($local -ne $remote) { Invoke-ProjectGit merge-base --is-ancestor $remote HEAD }
    $staged = @(Invoke-ProjectGit diff --cached --name-only --)
    if ($staged.Count) {
        if ([string]::IsNullOrWhiteSpace($Message)) { throw 'Supply a commit message.' }
        Invoke-ProjectGit diff --cached --check
        Invoke-ProjectGit commit -m $Message
    } elseif ($local -eq $remote) {
        throw 'No staged changes or commits to publish.'
    }
    $tip = Invoke-ProjectGit rev-parse HEAD
    Invoke-ProjectGit push origin "${tip}:refs/heads/main"
    $head = Invoke-ProjectGit ls-remote --exit-code origin refs/heads/main
    if (($head -split '\s+')[0] -ne $tip) { throw 'Remote verification failed.' }
    Write-Host "https://github.com/$repo/commit/$tip"
} finally {
    Pop-Location
}
