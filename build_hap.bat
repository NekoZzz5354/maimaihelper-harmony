@echo off
rem Windows 构建入口（只做转发）：真正的构建逻辑在 build_hap_win.sh。
rem
rem 上一版这里直接 call hvigorw.bat，而工程里并没有 hvigorw 包装脚本
rem （原来靠 command-line-tools 直调），所以双击必然报「找不到 hvigorw.bat」。
rem 现在改为调用 DevEco 安装目录里的 node + hvigor，并复用自签脚本。
setlocal
cd /d "%~dp0"

where bash >nul 2>nul
if errorlevel 1 (
  echo [!] 没找到 bash。
  echo     本工程的构建脚本都是 bash 写的，请先安装 Git for Windows，
  echo     或者直接用 DevEco Studio 打开工程点 Run / Build。
  pause
  exit /b 1
)

bash build_hap_win.sh
if errorlevel 1 (
  echo.
  echo [x] 构建失败，见上方输出。
  pause
  exit /b 1
)

pause
