@echo off
rem Context: Testers try the writer without touching the real website.
rem What it does: Start the writer in TEST mode, publishing to the test site.
rem Purpose: Practice and checks never appear on www.meetween.eu.
rem The block is parsed as a whole, so an automatic update of this file during
rem the launch cannot disturb it.
(
  powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\start-writer.ps1" --test %*
  if errorlevel 1 (
    echo.
    echo The writer did not start. Read the message above or send it to your technical contact.
    pause
    exit /b 1
  )
  exit /b 0
)
