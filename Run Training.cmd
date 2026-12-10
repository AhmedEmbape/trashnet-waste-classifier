@echo off
setlocal
pushd "%~dp0" || exit /b 1
if not exist ".venv\Scripts\python.exe" (
    call "Set Up Project.cmd"
    if errorlevel 1 goto failure
)
".venv\Scripts\python.exe" -B -m trashnet.prepare
if errorlevel 1 goto failure
".venv\Scripts\python.exe" -B -u -m trashnet.train cnn
if errorlevel 1 goto failure
".venv\Scripts\python.exe" -B -u -m trashnet.train mobilenetv2
if errorlevel 1 goto failure
".venv\Scripts\python.exe" -B -m trashnet.evaluate
if errorlevel 1 goto failure
echo See artifacts\evaluation\report.html for the new results.
pause
popd
exit /b 0

:failure
echo The training pipeline stopped. Check the step above.
pause
popd
exit /b 1
