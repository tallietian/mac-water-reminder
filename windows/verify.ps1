param(
    [ValidateSet("win-x64", "win-arm64")]
    [string]$Runtime = "win-x64"
)

$ErrorActionPreference = "Stop"
$projectRoot = $PSScriptRoot
$solution = Join-Path $projectRoot "WaterReminder.Windows.sln"
$tests = Join-Path $projectRoot "tests\WaterReminder.CoreTests\WaterReminder.CoreTests.csproj"

$dotnet = Get-Command dotnet -ErrorAction SilentlyContinue
if (-not $dotnet) {
    throw ".NET 10 SDK 未安装，无法执行验证。"
}

& dotnet build $solution --configuration Release
if ($LASTEXITCODE -ne 0) {
    throw "解决方案构建失败。"
}

& dotnet run --project $tests --configuration Release
if ($LASTEXITCODE -ne 0) {
    throw "核心规则测试失败。"
}

& (Join-Path $projectRoot "build.ps1") -Runtime $Runtime

$exe = Join-Path $projectRoot "artifacts\$Runtime\WaterReminder.exe"
if (-not (Test-Path $exe)) {
    throw "发布产物缺失：$exe"
}

$networkPatterns = @("HttpClient", "WebRequest", "TcpClient", "UdpClient", "Socket(")
$sourceFiles = Get-ChildItem (Join-Path $projectRoot "src") -Recurse -File -Include *.cs,*.xaml,*.csproj
foreach ($pattern in $networkPatterns) {
    $matches = $sourceFiles | Select-String -SimpleMatch $pattern
    if ($matches) {
        throw "发现未预期的联网调用标记：$pattern"
    }
}

Write-Host "验证通过：构建、核心规则、发布产物和无联网调用检查均正常。"
