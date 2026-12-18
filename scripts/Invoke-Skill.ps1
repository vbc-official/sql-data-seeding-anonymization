<#
.SYNOPSIS
PowerShell runner for standalone skill repository sql-data-seeding-anonymization.
#>
[CmdletBinding()]
param(
    [ValidateSet('Info', 'Checklist', 'Template', 'Validate', 'InstallLocal', 'Playbook')]
    [string]$Mode = 'Info',
    [string]$Path = '',
    [string]$TargetDir = '.agents/skills/sql-data-seeding-anonymization'
)

$ErrorActionPreference = 'Stop'
$SkillId = '070'
$SkillSlug = 'sql-data-seeding-anonymization'
$RepoUrl = 'https://github.com/vbc-official/sql-data-seeding-anonymization.git'

$RequiredInputs = @(
    @{ Field = 'Schema & PII Inventory'; Detail = 'List of tables and columns containing PII, secrets, API keys, or webhooks.' },
    @{ Field = 'Target Environment'; Detail = 'Local dev/CI minimal seed vs full-scale anonymized staging snapshot.' },
    @{ Field = 'Referential & Statistical Needs'; Detail = 'Foreign keys, unique constraints, and cardinality skew to preserve.' },
    @{ Field = 'Tooling'; Detail = 'PostgreSQL anonymizer / SQL scripts, pg_dump, or TypeScript/Python seeders.' }
)
$Checklist = @(
    'PII & secret column classification matrix.',
    'Isolated anonymization SQL pipeline with .invalid email and webhook sinkholing.',
    'Idempotent, deterministic dev/CI seed script with sequence reset.',
    'Automated post-anonymization verification script.'
)

$WorkflowSteps = @(
    @{ Step = 'Classify PII and Secret Columns'; Actions = @('Inventory every column across all tables and tag Direct PII (email, phone, SSN), Indirect PII (IP, DOB, zip), and Credentials/Webhooks (tokens, callback URLs).', 'Ensure third-party webhook URLs and OAuth tokens are wiped or replaced with sinkholes so staging never calls customer endpoints.') },
    @{ Step = 'Run Air-Gapped Anonymization Pipeline'; Actions = @('Restore production backup into an isolated, network-restricted staging-prep instance (never anonymize in-place on production).', 'Apply deterministic salted hashing (e.g., HMAC/SHA-256) for emails/usernames so joins and uniqueness stay intact without reversibility, and nullify/replace raw secrets.') },
    @{ Step = 'Preserve Distributions and Vacuum'; Actions = @('Keep foreign key IDs, timestamps, and tenant skew intact so EXPLAIN plans in staging reflect production.', 'Run VACUUM FULL or pg_dump from the anonymized instance so deleted/original PII pages do not linger in free space.') },
    @{ Step = 'Build Idempotent Local/CI Seeders'; Actions = @('Use fixed PRNG seeds and deterministic UUIDs/IDs with INSERT ... ON CONFLICT DO NOTHING/UPDATE.', 'Reset sequence counters (setval) if explicit integer IDs are inserted during seeding.') },
    @{ Step = 'Verify Zero PII Leakage'; Actions = @('Run automated assertions on the anonymized snapshot checking that no real email domains, phone patterns, or live webhook URLs remain.', 'Verify all application smoke tests pass against the seeded/anonymized dataset.') }
)
$Rules = @(
    'Deterministic Pseudonymization: ''user_'' || substr(encode(sha256((id || secret_salt)::bytea), ''hex''), 1, 12) || ''@example.invalid'' preserves uniqueness without exposing real emails.',
    'Safe Domain Rule: Always use .invalid or @example.com for synthesized emails so accidental mailers never deliver.',
    'Sequence Sync: After seeding explicit IDs, run SELECT setval(pg_get_serial_sequence(''tbl'', ''id''), COALESCE(MAX(id), 1)) FROM tbl;'
)

switch ($Mode) {
    'Info' {
        [PSCustomObject]@{
            Id = $SkillId
            Slug = $SkillSlug
            Title = 'Deterministic Database Seeding and Production PII Anonymization'
            Category = 'Database & SQL Engineering'
            RequiredInputs = $RequiredInputs.Count
            ChecklistItems = $Checklist.Count
            CloneCommand = "git clone $RepoUrl $TargetDir"
        } | Format-List
    }
    'Checklist' {
        for ($i = 0; $i -lt $Checklist.Count; $i++) {
            Write-Output ("{0}. [ ] {1}" -f ($i + 1), $Checklist[$i])
        }
    }
    'Playbook' {
        Write-Output "Playbook for $SkillSlug ($SkillId)"
        for ($i = 0; $i -lt $WorkflowSteps.Count; $i++) {
            Write-Output ("{0}. {1}" -f ($i + 1), $WorkflowSteps[$i].Step)
            foreach ($act in $WorkflowSteps[$i].Actions) { Write-Output "   - $act" }
        }
        Write-Output "Rules:"
        foreach ($r in $Rules) { Write-Output "  * $r" }
    }
    'Template' {
        $outPath = if ($Path) { $Path } else { "$SkillSlug-input.json" }
        $tpl = [ordered]@{}
        foreach ($item in $RequiredInputs) { $tpl[$item.Field] = '' }
        $tpl | ConvertTo-Json -Depth 4 | Set-Content -Path $outPath -Encoding UTF8
        Write-Output "Created template at $outPath"
    }
    'Validate' {
        if (-not $Path -or -not (Test-Path $Path)) { throw "Provide an existing JSON file via -Path." }
        $payload = Get-Content -Path $Path -Raw -Encoding UTF8 | ConvertFrom-Json
        $missing = @()
        $present = @()
        foreach ($item in $RequiredInputs) {
            $f = $item.Field
            $val = $payload.$f
            if ($null -eq $val -or [string]::IsNullOrWhiteSpace([string]$val)) { $missing += $f } else { $present += $f }
        }
        [PSCustomObject]@{ Skill = $SkillSlug; Ready = ($missing.Count -eq 0); Present = $present; Missing = $missing } | ConvertTo-Json -Depth 4
        if ($missing.Count -gt 0) { exit 2 }
    }
    'InstallLocal' {
        git clone $RepoUrl $TargetDir
    }
}
