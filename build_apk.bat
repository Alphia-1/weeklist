@echo off
chcp 65001 >nul
setlocal

REM ── WeekList 一键打包 ───────────────────────────────
set JAVA_HOME=D:\dev\jdk17
set ANDROID_HOME=D:\dev\android-sdk
set ANDROID_SDK_ROOT=D:\dev\android-sdk
set PUB_CACHE=D:\dev\pub-cache
set GRADLE_USER_HOME=D:\dev\gradle
set PUB_HOSTED_URL=https://pub.flutter-io.cn
set FLUTTER_STORAGE_BASE_URL=https://storage.flutter-io.cn
set PATH=D:\dev\flutter\bin;D:\dev\jdk17\bin;%PATH%

cd /d "%~dp0"

echo ============================================
echo   WeekList APK 打包
echo ============================================
echo.

call flutter pub get
if errorlevel 1 goto :fail

call flutter build apk --release
if errorlevel 1 goto :fail

echo.
echo ============================================
echo   打包完成
echo   APK: %cd%\build\app\outputs\flutter-apk\app-release.apk
echo ============================================
explorer "build\app\outputs\flutter-apk"
goto :end

:fail
echo.
echo [失败] 上面有报错信息，把它发给我。
pause
exit /b 1

:end
pause
