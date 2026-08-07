param(
    [ValidateSet("win-x64", "win-arm64")]
    [string]$Runtime = "win-x64",
    [switch]$FrameworkDependent
)

$ErrorActionPreference = "Stop"
$projectRoot = $PSScriptRoot
$project = Join-Path $projectRoot "src\WaterReminder.Windows\WaterReminder.Windows.csproj"
$output = Join-Path $projectRoot "artifacts\$Runtime"

$dotnet = Get-Command dotnet -ErrorAction SilentlyContinue
if (-not $dotnet) {
    throw ".NET 10 SDK 未安装。请先安装 Microsoft .NET 10 SDK，再重新运行。"
}

$sdkVersion = (& dotnet --version).Trim()
$sdkMajor = [int]($sdkVersion.Split('.')[0])
if ($sdkMajor -lt 10) {
    throw "需要 .NET 10 SDK，当前版本是 $sdkVersion。"
}

$selfContained = if ($FrameworkDependent) { "false" } else { "true" }
& dotnet publish $project `
    --configuration Release `
    --runtime $Runtime `
    --self-contained $selfContained `
    --output $output `
    /p:PublishSingleFile=true `
    /p:IncludeNativeLibrariesForSelfExtract=true `
    /p:EnableCompressionInSingleFile=true

if ($LASTEXITCODE -ne 0) {
    throw "Windows 发布构建失败，退出码：$LASTEXITCODE"
}

$exe = Join-Path $output "WaterReminder.exe"
if (-not (Test-Path $exe)) {
    throw "构建结束但未找到 $exe"
}

$license = Join-Path $output "LICENSE.txt"
if (-not (Test-Path $license)) {
    throw "构建结束但未找到许可证文件 $license"
}

Write-Host "构建完成：$exe"
Write-Host "运行时：$Runtime；自包含：$selfContained"
