param([Parameter(Mandatory)][string]$Archive)
$ErrorActionPreference = 'Stop'
if ([Environment]::OSVersion.Platform -ne [PlatformID]::Win32NT) { throw 'ARM64 smoke test requires Windows.' }
$repoRoot = Split-Path $PSScriptRoot -Parent
$package = Join-Path $repoRoot ('artifacts\arm64-package-smoke-' + [Guid]::NewGuid().ToString('N'))
if (-not (Test-Path -LiteralPath $archive)) { throw 'Native ARM64 runtime archive is missing.' }
New-Item -ItemType Directory -Path $package -Force | Out-Null
Expand-Archive -LiteralPath $archive -DestinationPath $package -Force
$exe = Join-Path $package 'Plain Craft Launcher (PCL) Download Fix.exe'
$webp = Join-Path $package '组件\libwebp.dll'
$sharpyuv = Join-Path $package '组件\libsharpyuv.dll'
$vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
$msbuild = if (Test-Path $vswhere) { & $vswhere -latest -products '*' -requires Microsoft.Component.MSBuild -find 'MSBuild\**\Bin\MSBuild.exe' | Select-Object -First 1 }
if (-not $msbuild) { throw 'MSBuild is required for the .NET Framework 4.8.1 ARM64 test.' }
& $msbuild (Join-Path $PSScriptRoot 'Arm64WebpSmoke.csproj') /p:Configuration=Release /m /v:minimal /nologo
if ($LASTEXITCODE -ne 0) { throw 'ARM64 WebP smoke test compilation failed.' }
$test = Join-Path $PSScriptRoot 'bin\Release\Arm64WebpSmoke.exe'
$testOutput = Split-Path $test -Parent
Copy-Item -LiteralPath $webp -Destination (Join-Path $testOutput 'libwebp.dll') -Force
Copy-Item -LiteralPath $sharpyuv -Destination (Join-Path $testOutput 'libsharpyuv.dll') -Force
& $test
if ($LASTEXITCODE -ne 0) { throw 'Native ARM64 WebP decode smoke test failed.' }
Add-Type -TypeDefinition 'using System;using System.Runtime.InteropServices;public static class Arm64ProcessArchitecture{[DllImport("kernel32.dll",SetLastError=true)]public static extern bool IsWow64Process2(IntPtr process,out ushort processMachine,out ushort nativeMachine);}'
function Assert-NativeArm64Process([string]$Path, [string]$Description) {
    $process = Start-Process -FilePath $Path -PassThru -WorkingDirectory (Split-Path $Path -Parent)
    try {
        Start-Sleep -Seconds 3
        $process.Refresh()
        if ($process.HasExited) { throw "$Description exited before its architecture could be checked (exit=$($process.ExitCode))." }
        [UInt16]$processMachine = 0
        [UInt16]$nativeMachine = 0
        if (-not [Arm64ProcessArchitecture]::IsWow64Process2($process.Handle, [ref]$processMachine, [ref]$nativeMachine)) { throw "IsWow64Process2 failed for $Description." }
        if ($nativeMachine -ne 0xAA64 -or $processMachine -ne 0) { throw "$Description is not native ARM64 (process=$('{0:X4}' -f $processMachine), native=$('{0:X4}' -f $nativeMachine))." }
        Write-Output "$Description is executing as native ARM64."
    } finally {
        $process.Refresh()
        if (-not $process.HasExited) { Stop-Process -Id $process.Id -Force -ErrorAction SilentlyContinue }
        $process.Dispose()
    }
}
Assert-NativeArm64Process $exe 'PCL launcher'
Assert-NativeArm64Process (Join-Path $package 'PCL.Update.exe') 'PCL updater'
Write-Output 'Native ARM64 package startup and WebP checks passed.'
