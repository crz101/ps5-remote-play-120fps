@echo off
REM SmoovPlay CAPTURE route (sweet spot): UG701 1440p60 NV12 -> RIFE half detail
REM -> FSR sharpened -> 120Hz. Best measured point: 120-121 fps, 33-35 ms.
REM Requires: capture card on a 10Gbps+ USB port (Thunderbolt works), PS5 HDMI
REM out with HDCP off, controller wired/bluetooth directly to the PS5.
setlocal
set CUDA_VISIBLE_DEVICES=1
set SMOOVPLAY_NO_CUDA_GL=1

set SMOOV=%LOCALAPPDATA%\Programs\SmoovPlay
"%SMOOV%\runtime\python\python.exe" -u "%SMOOV%\app\run.py" --source capture --capture "UGREEN 35871" --capture-fps 60 --capture-size 2560x1440 --display --engine trt --settings "%~dp0smoovplay-capture-settings.json" --hz 120 --scale 0.5
endlocal
