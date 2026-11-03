@echo off
rem Plays the MediWrist loop full screen, over and over, until you press Alt+F4.
rem Keep this file in the same folder as brag-loop.html and brag.mp4.
rem It starts muted: press M on the keyboard to turn the sound on or off.
start "" msedge --kiosk "%~dp0brag-loop.html" --edge-kiosk-type=fullscreen --no-first-run --autoplay-policy=no-user-gesture-required
