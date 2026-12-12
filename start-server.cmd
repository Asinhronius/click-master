@echo off
chcp 65001 >nul
cd /d "%~dp0"
title Клик Мастер — локальный сервер
echo.
echo Запускаю сервер и открываю игру в браузере...
start "" cmd /c "timeout /t 1 >nul & start http://127.0.0.1:8124/index.html"
node server.js
echo.
echo Сервер остановлен.
pause
