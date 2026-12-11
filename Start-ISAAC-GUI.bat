@echo off
:: Eleva privilegios de Administrador e inicia o ISAAC GUI sem janela de console extra
PowerShell -NoProfile -ExecutionPolicy Bypass -Command "Start-Process PowerShell -ArgumentList '-NoProfile -STA -WindowStyle Hidden -ExecutionPolicy Bypass -File ""%~dp0GUI\Isaac-GUI.ps1""' -Verb RunAs"
