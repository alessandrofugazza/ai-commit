
param(
    [switch]$Auto,
    [switch]$StagedOnly
)

# Verify Git repository
git rev-parse --show-toplevel 2>$null | Out-Null

if ($LASTEXITCODE -ne 0) {
    Write-Host "Not a Git repository." -ForegroundColor Red
    exit 1
}

# Stage changes
if (-not $StagedOnly) {
    git add -A

    if ($LASTEXITCODE -ne 0) {
        exit 1
    }
}

# Check for changes
git diff --cached --quiet

if ($LASTEXITCODE -eq 0) {
    Write-Host "No changes to commit."
    exit 0
}

# Display staged files
Write-Host "`nStaged changes:" -ForegroundColor Cyan
git diff --cached --stat

# Copilot instructions
$prompt = @"
Analyze the changes using git diff --cached.

Generate a Git commit message with:

- A concise, descriptive title in imperative mood.
- A blank line.
- A detailed body containing bullet points explaining
  the significant changes.

Focus on what changed and why, where evident.
Do not invent information.
Do not execute the commit.
Return only the commit message.
Do not use Markdown code fences.
"@

Write-Host "`nGenerating commit message..." -ForegroundColor Cyan

# Generate commit message
$result = copilot -p $prompt -s `
    --allow-tool="shell(git:diff)" `
    --no-ask-user

if ($LASTEXITCODE -ne 0) {
    Write-Host "Copilot generation failed." -ForegroundColor Red
    exit 1
}

$message = ($result -join "`n").Trim()

if ([string]::IsNullOrWhiteSpace($message)) {
    Write-Host "Empty commit message." -ForegroundColor Red
    exit 1
}

# Display generated message
Write-Host "`nGenerated commit message:" -ForegroundColor Green
Write-Host "----------------------------------------"
Write-Host $message
Write-Host "----------------------------------------"

# Optional confirmation
if (-not $Auto) {
    $confirmation = Read-Host "Commit these changes? [y/N]"

    if ($confirmation -ne "y") {
        Write-Host "Commit cancelled. Changes remain staged."
        exit 0
    }
}

# Execute commit using a temporary message file
$tempFile = [System.IO.Path]::GetTempFileName()

try {
    [System.IO.File]::WriteAllText(
        $tempFile,
        $message,
        [System.Text.UTF8Encoding]::new($false)
    )

    git commit -F $tempFile

    if ($LASTEXITCODE -ne 0) {
        Write-Host "Commit failed." -ForegroundColor Red
        exit 1
    }

    Write-Host "`nCommit successful." -ForegroundColor Green
}
finally {
    Remove-Item $tempFile -ErrorAction SilentlyContinue
}