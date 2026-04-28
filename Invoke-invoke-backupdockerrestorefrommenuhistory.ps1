$__extractedFunctionName = 'Invoke-BackupDockerRestoreFromMenuHistory'
$__extractedCommandName = 'Invoke-BackupDockerRestoreFromMenuHistory'
$__extractedScriptPath = $PSCommandPath
$__extractedArgs = @($args)
if ($__extractedArgs -contains '-SelfTest') {
    [pscustomobject]@{
        Function = $__extractedFunctionName
        Command = $__extractedCommandName
        Script = $__extractedScriptPath
        Exists = [bool](Test-Path -LiteralPath $__extractedScriptPath)
        Mode = 'SelfTest'
    } | ConvertTo-Json -Compress
    return
}

function Invoke-BackupDockerRestoreFromMenuHistory {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Path,
        [string]$DestinationPath
    )

    $rootPath = Resolve-BackupDockerProjectPath -Path $Path
    $invocation = Get-BackupLatestMenuInvocation -Path $rootPath
    if (-not $invocation) {
        throw "No prior menu invocation was found for $rootPath. Run the matching menu command once and retry unem2."
    }

    Write-Host "[UNEM2] Replaying $($invocation.FunctionName) for $rootPath (source: $($invocation.Source))" -ForegroundColor Cyan

    if ($invocation.Layer -le 1) {
        $singleDestinationPath = Resolve-BackupMenuRestoreDestinationPath -RootPath $rootPath -SourcePath $rootPath -DestinationRoot $DestinationPath
        if ($invocation.LegacySharedRepo) {
            return ,(Invoke-BackupDockerLegacySharedRestore -Path $rootPath -DestinationPath $singleDestinationPath)
        }

        $rootRepoSlug = Get-BackupMenuRepoSlug -Path $rootPath
        return ,(Invoke-BackupDockerLatestRestoreForRepoSlug -RepoSlug $rootRepoSlug -SourcePath $rootPath -DestinationPath $singleDestinationPath)
    }

    $folders = Get-BackupMenuFoldersAtLayer -Path $rootPath -Layer $invocation.Layer -SchemaVersion $invocation.SchemaVersion
    if (-not $folders) {
        throw "No layer-$($invocation.Layer) folders are available under $rootPath for unem2 restore."
    }

    $results = @()
    foreach ($folder in $folders) {
        $targetPath = Resolve-BackupMenuRestoreDestinationPath -RootPath $rootPath -SourcePath $folder.FullName -DestinationRoot $DestinationPath
        $folderRepoSlug = Get-BackupMenuRepoSlug -Path $folder.FullName
        $results += Invoke-BackupDockerLatestRestoreForRepoSlug -RepoSlug $folderRepoSlug -SourcePath $folder.FullName -DestinationPath $targetPath
    }

    return $results
}

& $__extractedCommandName @__extractedArgs