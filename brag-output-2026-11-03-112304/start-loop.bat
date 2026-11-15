@echo off
rem Plays the MediWrist loop full screen, over and over, until you press Alt+F4.
rem Keep this file in the same folder as brag-loop.html and brag.mp4.
rem It starts muted: press M on the keyboard to turn the sound on or off.
setlocal
cd /d "%~dp0"
set "PAGE="
if exist "brag-loop.html" set "PAGE=%CD%\brag-loop.html"
rem A second download is often renamed "brag-loop (1).html": use that if it is all there is.
if not defined PAGE for %%F in ("brag-loop*.html") do set "PAGE=%%~fF"
if not defined PAGE goto missing
start "" msedge --kiosk "%PAGE%" --edge-kiosk-type=fullscreen --no-first-run --autoplay-policy=no-user-gesture-required
exit /b 0

:missing
echo.
echo   brag-loop.html is not in the same folder as start-loop.bat.
echo   start-loop.bat is in: %CD%
echo.
echo   Put start-loop.bat, brag-loop.html and brag.mp4 together in one folder,
echo   then double-click start-loop.bat from that folder.
echo.
pause
