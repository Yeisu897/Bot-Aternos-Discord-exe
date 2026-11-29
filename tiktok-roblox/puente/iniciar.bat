@echo off
cd /d "%~dp0"
if not exist node_modules (
  echo Instalando la primera vez...
  call npm install
)
node index.js
pause
