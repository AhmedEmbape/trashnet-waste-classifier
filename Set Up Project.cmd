@echo off
setlocal
pushd "%~dp0" || exit /b 1
if exist ".venv\Scripts\python.exe" goto install
where py >nul 2>nul && (py -3.12 -m venv ".venv") || (python -m venv ".venv")
if errorlevel 1 goto missing_python

:install
".venv\Scripts\python.exe" -m pip --disable-pip-version-check install --index-url https://download.pytorch.org/whl/cpu torch==2.9.1 torchvision==0.24.1
if errorlevel 1 goto failure
".venv\Scripts\python.exe" -m pip --disable-pip-version-check install -r requirements.txt
if errorlevel 1 goto failure
echo TrashNet environment is ready.
popd
exit /b 0

:missing_python
echo Install Python 3.12 (64-bit) and run this file again.
:failure
popd
exit /b 1
