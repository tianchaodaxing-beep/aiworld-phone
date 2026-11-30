@echo off
setlocal
"%SystemRoot%\System32\chcp.com" 65001 >nul
set "NoDefaultCurrentDirectoryInExePath=1"
cd /d "%SystemRoot%\System32"
if errorlevel 1 goto :setup_failed
set "SIGNING_VENV=%LOCALAPPDATA%\aiworld-phone-signing-venv"
if not exist "%SIGNING_VENV%\Scripts\python.exe" (
    py.exe -3.11 -m venv "%SIGNING_VENV%"
    if errorlevel 1 goto :setup_failed
)
"%SIGNING_VENV%\Scripts\python.exe" -I -m pip --disable-pip-version-check install --require-hashes --only-binary=:all: -r "%~dp0requirements.txt" >nul 2>&1
if errorlevel 1 goto :download_failed
if "%~1"=="" (
    "%SIGNING_VENV%\Scripts\python.exe" -I -X utf8 "%~dp0create_signing_keys.py" --choose-output
) else (
    "%SIGNING_VENV%\Scripts\python.exe" -I -X utf8 "%~dp0create_signing_keys.py" %*
)
set "SIGNING_RESULT=%ERRORLEVEL%"
goto :done

:setup_failed
echo 无法准备签名工具。请确认已安装 Windows x64 版 Python 3.11。
set "SIGNING_RESULT=1"
goto :done

:download_failed
echo 下载签名工具依赖失败。请检查网络和 Python 软件包源设置，再运行一次。
set "SIGNING_RESULT=1"

:done
echo.
echo 按任意键关闭窗口。
pause >nul
exit /b %SIGNING_RESULT%
