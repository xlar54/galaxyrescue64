@echo off
setlocal
REM SUPER GALAXY RESCUE 64 (C64 + SuperCPU, 16 MB): make the art, assemble with 64tass, write the D81.
set PROJECT=galaxyrescue64
if not exist target mkdir target
del target\*.d81 target\*.lst target\*.lbl target\%PROJECT% 2>nul

python tools\build_assets.py
if errorlevel 1 exit /b 1

.\64tass.exe -C -B -Wall -Wno-long-branch -Wno-shadow -I src --cbm-prg -l target\%PROJECT%.lbl -L target\%PROJECT%.lst -o target\%PROJECT% src\main.asm
if errorlevel 1 exit /b 1

cd target
..\c1541.exe -format "galaxy rescue 64,gr" d81 %PROJECT%.d81 >nul
if errorlevel 1 (cd .. & exit /b 1)
..\c1541.exe -attach %PROJECT%.d81 -write %PROJECT% %PROJECT% >nul
if errorlevel 1 (cd .. & exit /b 1)
cd ..
echo Built target\%PROJECT%.d81
