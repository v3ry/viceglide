@echo off
cd /d "%~dp0"
"%~dp0runtime\python.exe" -I "%~dp0install.py"
if errorlevel 1 echo Installation stopped. See the error above.
pause
