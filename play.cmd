@echo off
for %%G in ("%~dp0tools\godot\*win64.exe") do start "" "%%G" --path "%~dp0." -- %*
