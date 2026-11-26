@echo off
setlocal

set "PROJECT_DIR=%~dp0"

if not exist "%PROJECT_DIR%frontend-panel\node_modules" (
  echo No se encontraron las dependencias del panel web.
  echo Ejecuta primero: cd frontend-panel ^&^& npm install
  exit /b 1
)

where flutter >nul 2>nul
if errorlevel 1 (
  echo No se encontro Flutter en PATH.
  exit /b 1
)

echo Abriendo el panel de administracion en http://localhost:5173/admin
start "Panel administrador" /D "%PROJECT_DIR%frontend-panel" cmd.exe /k "npm.cmd run dev -- --open /admin"

echo Abriendo la aplicacion cliente en Edge...
cd /d "%PROJECT_DIR%"
call flutter run -d edge --dart-define=API_URL=http://localhost:3000
exit /b %ERRORLEVEL%
