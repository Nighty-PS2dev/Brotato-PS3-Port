param(
    [string]$SdkRoot = $env:BROTATO_PSDK_ROOT
)

$ErrorActionPreference = 'Stop'

if (-not $SdkRoot) {
    throw 'Set BROTATO_PSDK_ROOT or pass -SdkRoot with the PSL1GHT SDK folder.'
}

$SdkRoot = (Resolve-Path -LiteralPath $SdkRoot).Path
$Psl1ghtRoot = Join-Path $SdkRoot 'psl1ght'
$Ps3devRoot = Join-Path $SdkRoot 'ps3dev'
$Bash = Join-Path $SdkRoot 'MinGW\msys\1.0\bin\bash.exe'

if (-not (Test-Path -LiteralPath (Join-Path $Psl1ghtRoot 'ppu_rules'))) {
    throw "PSL1GHT rules not found under $Psl1ghtRoot"
}
if (-not (Test-Path -LiteralPath $Bash)) {
    throw "SDK MSYS bash not found at $Bash"
}

function Convert-ToMsysPath([string]$Path) {
    $full = [System.IO.Path]::GetFullPath($Path).Replace('\', '/')
    if ($full -match '^([A-Za-z]):(.*)$') {
        return '/' + $Matches[1].ToLowerInvariant() + $Matches[2]
    }
    return $full
}

$sdkPosix = Convert-ToMsysPath $SdkRoot
$projectPosix = Convert-ToMsysPath (Split-Path -Parent $PSScriptRoot)
$command = 'export PS3DEV="' + $sdkPosix + '/ps3dev"; export PSL1GHT="' + $sdkPosix + '/psl1ght"; export PATH="' + $sdkPosix + '/MinGW/Python27:' + $sdkPosix + '/MinGW/msys/1.0/bin:' + $sdkPosix + '/MinGW/bin:' + $sdkPosix + '/ps3dev/bin:' + $sdkPosix + '/ps3dev/ppu/bin:' + $sdkPosix + '/ps3dev/spu/bin:$PATH"; cd "' + $projectPosix + '" && make clean all'

& $Bash -c $command
if ($LASTEXITCODE -ne 0) {
    throw "PSL1GHT build failed with exit code $LASTEXITCODE"
}

$package = Join-Path (Split-Path -Parent $PSScriptRoot) 'brotato_ps3.pkg'
$eboot = Join-Path (Split-Path -Parent $PSScriptRoot) 'build\pkg\USRDIR\EBOOT.BIN'
if (-not (Test-Path -LiteralPath $eboot) -or (Get-Item -LiteralPath $eboot).Length -eq 0) {
    throw "PSL1GHT reported success but did not create EBOOT.BIN at $eboot"
}
if (-not (Test-Path -LiteralPath $package) -or (Get-Item -LiteralPath $package).Length -eq 0) {
    throw "PKG output was not created at $package"
}
