@echo off
chcp 65001 >nul
cd /d "%~dp0"

echo ============================================
echo   推送 WeekList 到 GitHub
echo ============================================
echo.
echo 1) 如果弹出 GitHub 登录窗口，点 "Sign in with browser"
echo 2) 浏览器里点 "Authorize"
echo 3) 回到这个窗口等它跑完
echo.
echo 正在推送，请稍等...
echo.

git push -u origin main

if %errorlevel%==0 (
    echo.
    echo ============================================
    echo   推送成功
    echo   https://github.com/Alphia-1/weeklist
    echo ============================================
) else (
    echo.
    echo ============================================
    echo   推送失败，把上面的报错截图发我
    echo ============================================
)

echo.
pause
