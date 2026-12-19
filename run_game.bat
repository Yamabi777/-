@echo off
setlocal
set "ROOT=%~dp0"
if "%GODOT_EXE%"=="" (
  if exist "C:\Users\igor\Desktop\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe" (
    set "GODOT_EXE=C:\Users\igor\Desktop\Godot_v4.8-stable_win64.exe\Godot_v4.8-stable_win64.exe"
  ) else if exist "C:\Users\n8989\Desktop\Godot_v4.8-stable_win64.exe" (
    set "GODOT_EXE=C:\Users\n8989\Desktop\Godot_v4.8-stable_win64.exe"
  ) else (
    set "GODOT_EXE=godot"
  )
)
if not exist "%ROOT%.godot\global_script_class_cache.cfg" (
  echo [Otradnaya] First launch after clone: importing resources, please wait ~30-60 s...
  "%GODOT_EXE%" --headless --path "%ROOT%." --import
  if errorlevel 1 (
    echo [Otradnaya] Import failed. Open the project once in Godot editor, then run again.
    exit /b 1
  )
)
echo [Otradnaya] Starting game...
"%GODOT_EXE%" --path "%ROOT%." %*
