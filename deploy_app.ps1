# ========================================================
# AppliQ - Auto Bump, Build, GitHub Pages + Release Deploy
# ========================================================
param(
    [ValidateSet("patch", "minor", "major", "none", "")]
    [string]$Bump = "",
    [switch]$SkipGitPush,
    [switch]$ForceBuild
)

function Read-AppliQSigningConfig {
    param([string]$ConfigPath)

    if (!(Test-Path -LiteralPath $ConfigPath -PathType Leaf)) {
        throw "Missing signing configuration: $ConfigPath"
    }

    $config = @{}
    foreach ($line in Get-Content -LiteralPath $ConfigPath -ErrorAction Stop) {
        if ($line -match '^\s*(?:#|!|$)') { continue }
        if ($line -notmatch '^\s*([A-Za-z][A-Za-z0-9]*)\s*=(.*)$') {
            throw "Invalid signing configuration in $ConfigPath. Use name=value and forward slashes in paths."
        }
        $name, $value = $Matches[1], $Matches[2]
        if ($config.ContainsKey($name)) { throw "Duplicate $name in $ConfigPath." }
        $config[$name] = $value
    }

    foreach ($name in @('storeFile', 'storePassword', 'keyAlias', 'keyPassword', 'certificateSha256')) {
        if ([string]::IsNullOrWhiteSpace($config[$name])) { throw "Missing $name in $ConfigPath." }
    }
    $config.certificateSha256 = ($config.certificateSha256 -replace '[:\s]', '').ToLowerInvariant()
    if ($config.certificateSha256 -notmatch '^[0-9a-f]{64}$') {
        throw "Invalid certificateSha256 in $ConfigPath."
    }

    $configDirectory = Split-Path -Parent (Resolve-Path -LiteralPath $ConfigPath).Path
    foreach ($name in @('storeFile', 'lineageFile')) {
        if (!$config.ContainsKey($name)) { continue }
        $path = $config[$name]
        if (![IO.Path]::IsPathRooted($path)) { $path = Join-Path $configDirectory $path }
        if (!(Test-Path -LiteralPath $path -PathType Leaf)) { throw "File for $name in $ConfigPath is missing." }
        $config[$name] = (Resolve-Path -LiteralPath $path).Path
    }

    return $config
}

$legacySigning = Read-AppliQSigningConfig 'android/key.properties'
$releaseSigning = Read-AppliQSigningConfig 'android/rotation.properties'
if (!$releaseSigning.lineageFile) { throw 'Set lineageFile in android/rotation.properties.' }

$expectedReleaseSigner = $releaseSigning.certificateSha256
if (![string]::IsNullOrWhiteSpace($env:APPLIQ_RELEASE_CERT_SHA256)) {
    $approvedOverride = ($env:APPLIQ_RELEASE_CERT_SHA256 -replace '[:\s]', '').ToLowerInvariant()
    if ($approvedOverride -ne $expectedReleaseSigner) {
        throw 'APPLIQ_RELEASE_CERT_SHA256 must match the new certificate in android/rotation.properties. Clear any old override.'
    }
}
if ($legacySigning.certificateSha256 -eq $expectedReleaseSigner) {
    throw 'Signing rotation requires a release certificate different from the legacy certificate.'
}

$apkSigner = Get-Command apksigner -CommandType Application -ErrorAction SilentlyContinue |
    Select-Object -First 1 -ExpandProperty Source
if (!$apkSigner) {
    $sdkRoot = $env:ANDROID_HOME
    if (!$sdkRoot) { $sdkRoot = $env:ANDROID_SDK_ROOT }
    if (!$sdkRoot) { $sdkRoot = Join-Path $env:LOCALAPPDATA 'Android\Sdk' }
    $apkSigner = Get-ChildItem -LiteralPath (Join-Path $sdkRoot 'build-tools') -Directory -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -match '^\d+\.\d+\.\d+$' -and [version]$_.Name -ge [version]'33.0.1' } |
        Sort-Object { [version]$_.Name } -Descending |
        ForEach-Object { Join-Path $_.FullName 'apksigner.bat' } |
        Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } |
        Select-Object -First 1
}
if (!$apkSigner) { throw 'Android SDK Build Tools 33.0.1 or later is required for signing rotation.' }

function Assert-AppliQApkSigner {
    param(
        [string]$ApkPath,
        [string]$ExpectedFingerprint,
        [int]$MinSdk,
        [int]$MaxSdk
    )

    $verifyArgs = @('verify', '--print-certs')
    if ($MinSdk) { $verifyArgs += @('--min-sdk-version', "$MinSdk") }
    if ($MaxSdk) { $verifyArgs += @('--max-sdk-version', "$MaxSdk") }
    $signatureInfo = & $apkSigner @verifyArgs $ApkPath
    if ($LASTEXITCODE -ne 0) { throw 'APK signature verification failed.' }

    # Some Build Tools show both v3 and v3.1 certificates even when the
    # requested SDK range starts at 33. Use each signer's advertised range.
    $rangePattern = '^\s*(?:V[1-4](?:\.\d+)?\s+)?Signer(?:\s+#\d+)?:?\s+\(minSdkVersion=(\d+)(?: \(dev release=true\))?,\s*maxSdkVersion=(\d+)\):?\s+certificate SHA-256 digest:\s*([0-9a-f]{64})\s*$'
    $schemePattern = '^\s*(?:(V[1-4](?:\.\d+)?)\s+)?Signer(?:\s+#\d+)?:?\s+certificate SHA-256 digest:\s*([0-9a-f]{64})\s*$'
    $fingerprints = @(
        foreach ($line in $signatureInfo) {
            if ($line -match $rangePattern) {
                $signerMin = [int]$Matches[1]
                $signerMax = [int]$Matches[2]
                if ((!$MaxSdk -or $signerMin -le $MaxSdk) -and
                    (!$MinSdk -or $signerMax -ge $MinSdk)) {
                    $Matches[3].ToLowerInvariant()
                }
            } elseif ($line -match $schemePattern) {
                $scheme = $Matches[1]
                if (($MinSdk -ge 33 -and $scheme -eq 'V3.1') -or
                    ($MinSdk -lt 33 -and $scheme -ne 'V3.1')) {
                    $Matches[2].ToLowerInvariant()
                }
            }
        }
    )
    $fingerprints = @($fingerprints | Sort-Object -Unique)
    if ($fingerprints.Count -ne 1 -or $fingerprints[0] -ne $ExpectedFingerprint) {
        $range = if ($MinSdk) { "SDK $MinSdk and newer" } elseif ($MaxSdk) { "SDK $MaxSdk and older" } else { 'all supported SDKs' }
        throw "Could not confirm the approved certificate for $range in $ApkPath. Distinct matching signer certificates reported: $($fingerprints.Count)."
    }
}

Write-Host "--- Memulai proses Auto-Deploy AppliQ ---" -ForegroundColor Cyan

# 1. Ambil & Kelola Versi (Auto-Bump Support)
$pubspec = Get-Content "pubspec.yaml" -Raw
if ($pubspec -match "version:\s*([^\s#]+)") {
    $fullVersion = $Matches[1].Trim()
    $versionParts = ($fullVersion -split '\+')
    $versionName = $versionParts[0]
    $buildNumber = if ($versionParts.Length -gt 1) { [int]$versionParts[1] } else { 1 }
} else {
    Write-Host "[ERROR] Gagal membaca versi dari pubspec.yaml" -ForegroundColor Red
    exit 1
}

if (-not $Bump) {
    if ([Environment]::UserInteractive) {
        $vParts = $versionName.Split('.')
        $pPatch = if ($vParts.Length -gt 2) { "$($vParts[0]).$($vParts[1]).$([int]$vParts[2] + 1)" } else { "$versionName.1" }
        $pMinor = if ($vParts.Length -gt 1) { "$($vParts[0]).$([int]$vParts[1] + 1).0" } else { "$versionName.0" }
        $pMajor = "$([int]$vParts[0] + 1).0.0"

        Write-Host "Versi saat ini: v$versionName (Build: $buildNumber)" -ForegroundColor Cyan
        Write-Host "Pilih Bump Versi:" -ForegroundColor Yellow
        Write-Host "  [1] Patch ($versionName -> $pPatch)"
        Write-Host "  [2] Minor ($versionName -> $pMinor)"
        Write-Host "  [3] Major ($versionName -> $pMajor)"
        Write-Host "  [Enter] Lewati / Gunakan versi saat ini"
        $choice = Read-Host "Pilihan [1/2/3/Enter]"
        if ($choice -eq "1") { $Bump = "patch" }
        elseif ($choice -eq "2") { $Bump = "minor" }
        elseif ($choice -eq "3") { $Bump = "major" }
    }
}

# Build 9 was signed only with the legacy certificate.
if ($buildNumber -le 9 -and (!$Bump -or $Bump -eq 'none')) {
    throw 'Choose a version bump for the first release with signing rotation.'
}

if ($Bump -and $Bump -ne "none") {
    $v = $versionName.Split('.')
    $major = [int]$v[0]
    $minor = if ($v.Length -gt 1) { [int]$v[1] } else { 0 }
    $patch = if ($v.Length -gt 2) { [int]$v[2] } else { 0 }
    $newBuild = $buildNumber + 1

    switch ($Bump.ToLower()) {
        "patch" { $patch++ }
        "minor" { $minor++; $patch = 0 }
        "major" { $major++; $minor = 0; $patch = 0 }
    }
    $newVersionName = "$major.$minor.$patch"
    $newFullVersion = "$newVersionName+$newBuild"

    Write-Host "[BUMP] Menaikkan versi: $versionName+$buildNumber -> $newFullVersion" -ForegroundColor Green

    # Update pubspec.yaml
    $pubspec = $pubspec -replace "version:\s*[^\s#]+", "version: $newFullVersion"
    $pubspec | Set-Content "pubspec.yaml" -NoNewline

    # Update lib/core/config/app_config.dart
    $appConfigPath = "lib\core\config\app_config.dart"
    if (Test-Path $appConfigPath) {
        $appConfigContent = Get-Content $appConfigPath -Raw
        $appConfigContent = $appConfigContent -replace "static const String appVersion = '[^']+';", "static const String appVersion = '$newVersionName';"
        $appConfigContent = $appConfigContent -replace "static const int buildNumber = \d+;", "static const int buildNumber = $newBuild;"
        $appConfigContent | Set-Content $appConfigPath -NoNewline
        Write-Host "[OK] Versi di $appConfigPath diperbarui ke $newVersionName" -ForegroundColor Green
    }

    $versionName = $newVersionName
    $fullVersion = $newFullVersion
}

Write-Host "[OK] Versi target release: v$versionName (Full: $fullVersion)" -ForegroundColor Green

# Build from the current source and public client configuration.
$apkPath = "build\app\outputs\flutter-apk\app-release.apk"
if ($ForceBuild -and (Test-Path -LiteralPath $apkPath)) {
    Remove-Item -LiteralPath $apkPath -Force -ErrorAction Stop
}

$buildArgs = @("build", "apk", "--release", "--obfuscate", "--split-debug-info=build/app/outputs/symbols")
$clientConfigKeys = @('SUPABASE_URL', 'SUPABASE_ANON_KEY', 'GOOGLE_WEB_CLIENT_ID', 'USE_MOCK_DATA')
if (Test-Path -LiteralPath '.env' -PathType Leaf) {
    $clientConfig = @{}
    foreach ($line in Get-Content -LiteralPath '.env') {
        if ($line -notmatch '^\s*(?:export\s+)?([A-Z_][A-Z0-9_]*)\s*=\s*(.*?)\s*$') { continue }
        $name = $Matches[1]
        $value = $Matches[2]
        if ($name -cnotin $clientConfigKeys) { continue }
        if ($value -match '^([''"])(.*)\1\s*(?:#.*)?$') {
            $value = $Matches[2]
        } else {
            $value = ($value -replace '\s+#.*$', '').Trim()
        }
        $clientConfig[$name] = $value
    }
    foreach ($name in $clientConfigKeys) {
        if ($clientConfig.ContainsKey($name)) {
            $buildArgs += "--dart-define=$name=$($clientConfig[$name])"
        }
    }
}

flutter @buildArgs
if ($LASTEXITCODE -ne 0 -or !(Test-Path -LiteralPath $apkPath -PathType Leaf)) {
    throw 'Release APK build failed.'
}

$rotatedApkPath = Join-Path (Split-Path -Parent $apkPath) 'app-release-rotated.apk'
$credentialPrefix = 'APPLIQ_SIGN_' + [Guid]::NewGuid().ToString('N')
$legacyStoreEnv = $credentialPrefix + '_OLD_STORE'
$legacyKeyEnv = $credentialPrefix + '_OLD_KEY'
$releaseStoreEnv = $credentialPrefix + '_NEW_STORE'
$releaseKeyEnv = $credentialPrefix + '_NEW_KEY'

try {
    Assert-AppliQApkSigner -ApkPath $apkPath -ExpectedFingerprint $legacySigning.certificateSha256
    [Environment]::SetEnvironmentVariable($legacyStoreEnv, $legacySigning.storePassword)
    [Environment]::SetEnvironmentVariable($legacyKeyEnv, $legacySigning.keyPassword)
    [Environment]::SetEnvironmentVariable($releaseStoreEnv, $releaseSigning.storePassword)
    [Environment]::SetEnvironmentVariable($releaseKeyEnv, $releaseSigning.keyPassword)

    $signArgs = @(
        'sign',
        '--ks', $legacySigning.storeFile,
        '--ks-key-alias', $legacySigning.keyAlias,
        '--ks-pass', "env:$legacyStoreEnv",
        '--key-pass', "env:$legacyKeyEnv",
        '--next-signer',
        '--ks', $releaseSigning.storeFile,
        '--ks-key-alias', $releaseSigning.keyAlias,
        '--ks-pass', "env:$releaseStoreEnv",
        '--key-pass', "env:$releaseKeyEnv",
        '--lineage', $releaseSigning.lineageFile,
        '--rotation-min-sdk-version', '33',
        '--v4-signing-enabled', 'false',
        '--out', $rotatedApkPath,
        $apkPath
    )
    & $apkSigner @signArgs
    if ($LASTEXITCODE -ne 0) { throw 'APK signing rotation failed.' }
} finally {
    foreach ($name in @($legacyStoreEnv, $legacyKeyEnv, $releaseStoreEnv, $releaseKeyEnv)) {
        [Environment]::SetEnvironmentVariable($name, $null)
    }
}

# Verify the certificate selected by each Android platform range.
Assert-AppliQApkSigner -ApkPath $rotatedApkPath -ExpectedFingerprint $legacySigning.certificateSha256 -MaxSdk 32
Assert-AppliQApkSigner -ApkPath $rotatedApkPath -ExpectedFingerprint $expectedReleaseSigner -MinSdk 33

# 3. Bersihkan Folder Public (Jangan masukkan file apk/bin agar deploy tidak terblokir)
Write-Host "--- Membersihkan file lama di folder public ---" -ForegroundColor Yellow
if (!(Test-Path "public")) { New-Item -ItemType Directory -Path "public" | Out-Null }

Remove-Item "public\AppliQ_*.bin" -ErrorAction SilentlyContinue
Remove-Item "public\*.apk" -ErrorAction SilentlyContinue
Remove-Item "public\app.bin" -ErrorAction SilentlyContinue

$namedApkName = "AppliQ-v$versionName-release.apk"
$namedApkPath = Join-Path (Split-Path -Parent $apkPath) $namedApkName
Copy-Item -LiteralPath $rotatedApkPath -Destination $namedApkPath -Force -ErrorAction Stop
Write-Host "[OK] Menyiapkan paket rilis bernama: $namedApkName" -ForegroundColor Green

# 4. Sinkronisasi Versi di Landing Page (public\index.html)
Write-Host "--- Sinkronisasi Versi di Landing Page ---" -ForegroundColor Yellow
$indexPath = "public\index.html"
if (Test-Path $indexPath) {
    $content = Get-Content $indexPath -Raw
    $newContent = $content

    # Ganti placeholder {{VERSION}} jika ada
    $newContent = $newContent -replace '\{\{VERSION\}\}', $versionName

    # Ganti link download rilis APK (baik di tombol download maupun QR code)
    $newContent = $newContent -replace 'releases/download/v[^/]+/[^"''\s`&]+\.apk', "releases/download/v$versionName/$namedApkName"

    # Ganti teks versi di button badge, button text, dan QR card footer
    $newContent = $newContent -replace '<span>v[0-9]+\.[0-9]+\.[0-9]+</span>', "<span>v$versionName</span>"
    $newContent = $newContent -replace '<span>v\{\{VERSION\}\}</span>', "<span>v$versionName</span>"
    $newContent = $newContent -replace '<span>v[0-9]+\.[0-9]+\.[0-9]+(\+[0-9]+)?\s+RELEASE</span>', "<span>v$versionName RELEASE</span>"
    $newContent = $newContent -replace '<span>v\{\{VERSION\}\}\s+RELEASE</span>', "<span>v$versionName RELEASE</span>"
    $newContent = $newContent -replace 'Download (Free )?APK \(v[0-9]+\.[0-9]+\.[0-9]+\)', "Download APK (v$versionName)"
    $newContent = $newContent -replace 'Download (Free )?APK \(v\{\{VERSION\}\}\)', "Download APK (v$versionName)"
    $newContent = $newContent -replace 'aria-label="Download AppliQ version [^"]+"', "aria-label=""Download AppliQ version $versionName"""

    if ($newContent -ne $content) {
        $newContent | Set-Content $indexPath -NoNewline
        Write-Host "[OK] Versi di public\index.html berhasil diperbarui ke v$versionName" -ForegroundColor Green
    } else {
        Write-Host "[INFO] Versi di public\index.html sudah sesuai (v$versionName)." -ForegroundColor Gray
    }
}

# 5. Auto-commit perubahan versi & Push ke GitHub (memicu deploy GitHub Pages)
if (-not $SkipGitPush) {
    $status = git status --porcelain pubspec.yaml lib/core/config/app_config.dart public/index.html
    if ($status) {
        Write-Host "[GIT] Menyimpan perubahan versi ke git..." -ForegroundColor Cyan
        git add pubspec.yaml lib/core/config/app_config.dart public/index.html
        git commit -m "chore(release): bump version to v$versionName" 2>$null
    }

    $currentBranch = (git rev-parse --abbrev-ref HEAD).Trim()
    Write-Host "--- Mengunggah Commit ke GitHub (branch: $currentBranch) & Memicu GitHub Pages ---" -ForegroundColor Yellow
    git push origin $currentBranch
    if ($LASTEXITCODE -ne 0) {
        Write-Host "[WARN] git push gagal! Pastikan koneksi & remote branch sudah sesuai." -ForegroundColor Yellow
    } else {
        Write-Host "[OK] Push berhasil! GitHub Actions akan otomatis deploy folder public ke GitHub Pages." -ForegroundColor Green
    }
} else {
    Write-Host "[INFO] Melewati auto-commit & git push (-SkipGitPush)." -ForegroundColor Gray
}

# 6. Buat GitHub Release dan Upload 1 File APK Bernama Versi (3x lebih cepat)
Write-Host "--- Membuat GitHub Release (v$versionName) ---" -ForegroundColor Yellow

$ghCmd = Get-Command gh -ErrorAction SilentlyContinue
if ($ghCmd) {
    $ghPath = $ghCmd.Source
} elseif (Test-Path "C:\Program Files\GitHub CLI\gh.exe") {
    $ghPath = "C:\Program Files\GitHub CLI\gh.exe"
} else {
    $ghPath = $null
}

$notes = "Auto Deploy Release v$versionName`n- Build executed on $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')`n- AppliQ Modern Job Application Tracker & Interview Companion"

if ($ghPath -and (Test-Path $ghPath)) {
    Write-Host "Menghapus tag lama (jika ada) via GitHub CLI..." -ForegroundColor Gray
    & $ghPath release delete "v$versionName" --cleanup-tag --yes 2>$null

    Write-Host "Mengunggah APK ($namedApkName) ke GitHub Releases..." -ForegroundColor Cyan
    & $ghPath release create "v$versionName" $namedApkPath --title "AppliQ v$versionName" --notes $notes

    if ($LASTEXITCODE -ne 0) {
        Write-Host "[ERROR] Membuat GitHub Release Gagal!" -ForegroundColor Red
    } else {
        Write-Host "[OK] Berhasil upload ke GitHub Releases!" -ForegroundColor Green
    }
} else {
    Write-Host "[WARN] GitHub CLI tidak ditemukan. Melewati upload release." -ForegroundColor Yellow
}

Write-Host "`n[OK] Selesai! Rilis AppliQ v$versionName telah diproses." -ForegroundColor DarkGreen
Write-Host "Link GitHub Pages     : https://myusiz3.github.io/AppliQ/" -ForegroundColor Cyan
Write-Host "Link Download APK     : https://github.com/MyusiZ3/AppliQ/releases/download/v$versionName/$namedApkName" -ForegroundColor Cyan
