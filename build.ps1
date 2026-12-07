param([string]$Configuration = 'Release', [switch]$NativeArm64)
$ErrorActionPreference = 'Stop'
$repoRoot = $PSScriptRoot
$privateSdk = Join-Path (Split-Path $repoRoot -Parent) 'tools\dotnet'
if (Test-Path (Join-Path $privateSdk 'dotnet.exe')) {
    $env:DOTNET_ROOT = $privateSdk
    $env:PATH = "$privateSdk;$env:PATH"
}
$dotnetPath = (Get-Command dotnet.exe -ErrorAction Stop).Source
$sdkVersion = (& $dotnetPath --version).Trim()
if ($LASTEXITCODE -ne 0) { throw '需要 .NET SDK 9 或更新版本。' }
$sdkRoot = Split-Path $dotnetPath -Parent
$env:DOTNET_MSBUILD_SDK_RESOLVER_CLI_DIR = $sdkRoot
$env:MSBuildSDKsPath = Join-Path $sdkRoot "sdk\$sdkVersion\Sdks"
$vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
$msbuildPath = if (Test-Path $vswhere) { & $vswhere -latest -products '*' -requires Microsoft.Component.MSBuild -find 'MSBuild\**\Bin\MSBuild.exe' | Select-Object -First 1 }
if (-not $msbuildPath) {
    $msbuildCommand = Get-Command MSBuild.exe -ErrorAction SilentlyContinue
    if ($msbuildCommand) { $msbuildPath = $msbuildCommand.Source }
}
if (-not $msbuildPath) { throw '需要 Visual Studio Build Tools 的 .NET 桌面构建工具和 .NET Framework Targeting Pack。' }
& $dotnetPath restore (Join-Path $repoRoot 'PCLCS\PCLCS.csproj') --verbosity minimal
if ($LASTEXITCODE -ne 0) { throw 'NuGet 还原失败。' }
$project = Join-Path $repoRoot 'Plain Craft Launcher 2\Plain Craft Launcher 2.vbproj'
$msbuildArgs = @($project, "/p:Configuration=$Configuration", '/m', '/v:minimal', '/nologo')
if ($NativeArm64) {
    $msbuildArgs += @('/p:TargetFrameworkVersion=v4.8.1', '/p:PlatformTarget=ARM64')
} else {
    $msbuildArgs += '/p:PlatformTarget=x64'
}
& $msbuildPath @msbuildArgs
if ($LASTEXITCODE -ne 0) { throw '启动器构建失败。' }
$output = Join-Path $repoRoot 'Plain Craft Launcher 2\bin'
if ($NativeArm64) {
    $updaterProject = Join-Path $repoRoot 'scripts\Updater.Arm64.csproj'
    & $msbuildPath $updaterProject "/p:Configuration=$Configuration" /m /v:minimal /nologo
    if ($LASTEXITCODE -ne 0) { throw 'ARM64 更新工具构建失败。' }
    $updater = Join-Path $repoRoot "scripts\bin\$Configuration\PCL.Update.exe"
    Copy-Item -LiteralPath $updater -Destination (Join-Path $output 'PCL.Update.exe') -Force
    $configPath = Join-Path $output 'Plain Craft Launcher 2.exe.config'
    [xml]$config = Get-Content -LiteralPath $configPath -Raw
    $runtime = $config.SelectSingleNode('/configuration/startup/supportedRuntime')
    if (-not $runtime) { throw 'ARM64 构建缺少 .NET Framework 启动配置。' }
    $runtime.SetAttribute('sku', '.NETFramework,Version=v4.8.1')
    $config.Save($configPath)
} else {
    $compiler = Join-Path (Split-Path $msbuildPath -Parent) 'Roslyn\csc.exe'
    & $compiler /nologo /target:winexe /platform:x64 /r:System.Core.dll /r:System.Xml.Linq.dll /r:System.Windows.Forms.dll "/out:$output\PCL.Update.exe" (Join-Path $repoRoot 'scripts\Updater.cs')
    if ($LASTEXITCODE -ne 0) { throw '更新工具构建失败。' }
}
Write-Output (Join-Path $output 'Plain Craft Launcher 2.exe')
