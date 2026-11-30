@echo off
REM SmoovPlay 120fps interpolation stage (RTX 5090 tuned).
REM Called by one-click-launch.ps1; also usable standalone once a chiaki stream runs.
setlocal
set CUDA_VISIBLE_DEVICES=1
set CHIAKI_FRAMETAP=1
set SMOOVPLAY_NO_CUDA_GL=1

set SMOOV=%LOCALAPPDATA%\Programs\SmoovPlay
if exist "%LOCALAPPDATA%\Programs\LibTV Desktop\resources\media-runtime\bin" (
  set PATH=%LOCALAPPDATA%\Programs\LibTV Desktop\resources\media-runtime\bin;%PATH%
)

"%SMOOV%\runtime\python\python.exe" "%SMOOV%\app\run.py" --chiaki --display ^
  --engine trt --chiaki-decoder cuda ^
  --settings "%~dp0smoovplay-settings.json" ^
  --hz 120 --scale 1.0
endlocal
