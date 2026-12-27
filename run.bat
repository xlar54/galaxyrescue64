@echo off
call "%~dp0build.bat"
if errorlevel 1 exit /b 1
set VICE=C:\Emulation\Commodore\vice\GTK3VICE-3.9-win64\bin
REM VICE -autostart does nothing with the SuperCPU DOS 2.04 ROM, so the LOAD is typed instead
start "" "%VICE%\xscpu64.exe" -simmsize 16 -drive8type 1581 -scpu64 "C:\Emulation\Commodore\roms\CMD\supercpu_dos_204.bin" -8 "%~dp0target\galaxyrescue64.d81" -keybuf-delay 4 -keybuf "load\x22*\x22,8,1\x0drun\x0d"
