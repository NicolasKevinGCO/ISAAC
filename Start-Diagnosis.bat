@echo off
:: Solicita privilégios de Administrador e roda o launcher ignorando bloqueios
PowerShell -NoProfile -ExecutionPolicy Bypass -Command "& {Start-Process PowerShell -ArgumentList '-NoProfile -ExecutionPolicy Bypass -File ""%~dp0Core\Diagnosis-Launcher.ps1""' -Verb RunAs}"