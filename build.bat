; ============================================================
; build.bat
; Build script to assemble and link all modules
; ============================================================
@echo off
REM Clean old build files
if exist *.obj del *.obj
if exist *.exe del *.exe

echo Assembling modules...
REM Assemble each module
ml /c /Fo data.obj data.asm
ml /c /Fo util.obj util.asm
ml /c /Fo board.obj board.asm
ml /c /Fo moves.obj moves.asm
ml /c /Fo eval.obj eval.asm
ml /c /Fo ui.obj ui.asm
ml /c /Fo main.obj main.asm

echo Linking...
REM Link all object files
link /SUBSYSTEM:CONSOLE /out:chess_engine.exe data.obj util.obj board.obj moves.obj eval.obj ui.obj main.obj Irvine32.lib kernel32.lib

echo Build complete!
echo Run: chess_engine.exe
