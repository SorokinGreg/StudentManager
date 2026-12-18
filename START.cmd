@echo off
setlocal
title StudentManager Backend

if not "%~1"=="" if /I not "%~1"=="--adb-reverse" (
    echo Usage: START.cmd [--adb-reverse]
    exit /b 1
)

if defined JAVA_HOME (
    if not exist "%JAVA_HOME%\bin\java.exe" (
        echo JAVA_HOME must point to a JDK 17 installation.
        exit /b 1
    )
    set "PATH=%JAVA_HOME%\bin;%PATH%"
)
where java.exe >nul 2>&1
if errorlevel 1 (
    echo Install JDK 17 and set JAVA_HOME or add Java to PATH.
    exit /b 1
)

echo Checking Java...
java -version
if errorlevel 1 exit /b 1

if /I "%~1"=="--adb-reverse" (
    where adb.exe >nul 2>&1
    if errorlevel 1 (
        echo Warning: ADB is unavailable. Starting backend without ADB reverse.
    ) else (
        adb -e reverse tcp:8080 tcp:8080
        if errorlevel 1 echo Warning: ADB reverse failed. Starting backend anyway.
    )
)

pushd "%~dp0crudSpringBoot" || exit /b 1
echo Starting Spring Boot...
powershell.exe -NoProfile -Command "if ([string]::IsNullOrWhiteSpace($env:DB_PASSWORD)) { $env:DB_PASSWORD = [System.Net.NetworkCredential]::new('', (Read-Host 'PostgreSQL password' -AsSecureString)).Password }; if ([string]::IsNullOrWhiteSpace($env:DB_PASSWORD)) { Write-Error 'DB_PASSWORD is required.'; exit 1 }; & '.\gradlew.bat' --no-daemon bootRun; exit $LASTEXITCODE"
set "START_EXIT=%ERRORLEVEL%"
popd
exit /b %START_EXIT%
