@echo off
setlocal
rem Run in an x64 MSVC developer prompt. Args: VISE sdk/include.
if not exist "%~1\vise.hpp" exit /b 2
set "opts=/nologo /std:c++20 /utf-8 /EHsc /O2 /MT /W3 /I"%~1""
cl %opts% /LD mr01-look.cpp user32.lib dinput8.lib dxguid.lib xinput9_1_0.lib /link /OUT:mr01-look.asi || exit /b 1
cl %opts% test.cpp user32.lib dinput8.lib dxguid.lib xinput9_1_0.lib /link /OUT:test.exe || exit /b 1
.\test.exe || exit /b 1
