@echo off
setlocal
pushd "%~dp0" || exit /b 1
if not exist ".venv\Scripts\python.exe" (
    call "Set Up Project.cmd"
    if errorlevel 1 goto failure
)
echo Starting the TrashNet demo. Keep this window open.
".venv\Scripts\python.exe" -X utf8 -B -m trashnet.demo %*
if errorlevel 1 goto failure
popd
exit /b 0

:failure
echo The demo could not start. See README.md for setup details.
pause
popd
exit /b 1
