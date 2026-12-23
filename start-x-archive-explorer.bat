@echo off
setlocal EnableExtensions DisableDelayedExpansion

cd /d "%~dp0"
if not exist "instance" mkdir "instance"

echo =============================================================
echo                  X ARCHIVE EXPLORER
echo       Local-first intelligence for X account archives
echo =============================================================
echo.

echo [1/7] Preparing virtual environment...
where py >nul 2>&1
if errorlevel 1 (
  echo Python launcher "py" was not found. Please install Python 3.12+ and try again.
  goto :fail
)

if not exist ".venv\Scripts\python.exe" (
  py -3 -m venv .venv
  if errorlevel 1 goto :fail
)

set "PY=.venv\Scripts\python.exe"
set "FLASK=.venv\Scripts\flask.exe"
"%PY%" -c "import sys; sys.exit(sys.version_info < (3, 12))"
if errorlevel 1 (
  echo Python 3.12 or newer is required.
  goto :fail
)

echo [2/7] Installing dependencies...
"%PY%" -m pip install --disable-pip-version-check -r requirements.txt
if errorlevel 1 goto :fail

echo [3/7] Resolving runtime configuration...
if "%XAE_ENV%"=="" set "XAE_ENV=development"
set "XAE_SECRET_KEY_GENERATED="
set "BOOTSTRAP_FILE=instance\bootstrap-admin-password.txt"
if not defined XAE_ADMIN_USERNAME set "XAE_ADMIN_USERNAME=admin"
if not defined XAE_ADMIN_EMAIL set "XAE_ADMIN_EMAIL=admin@localhost"
if "%XAE_AUTO_CREATE_SCHEMA%"=="" set "XAE_AUTO_CREATE_SCHEMA=false"
if "%XAE_HOST%"=="" set "XAE_HOST=127.0.0.1"
set "XAE_BROWSER_HOST=%XAE_HOST%"
if "%XAE_BROWSER_HOST%"=="0.0.0.0" set "XAE_BROWSER_HOST=127.0.0.1"
if "%XAE_BROWSER_HOST%"=="::" set "XAE_BROWSER_HOST=127.0.0.1"

if not defined XAE_SECRET_KEY (
  if /I not "%XAE_ENV%"=="development" (
    echo XAE_SECRET_KEY is required when XAE_ENV is not development.
    goto :fail
  )
  for /f "usebackq delims=" %%A in (`powershell -NoProfile -Command "$bytes = New-Object byte[] 48; [System.Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes); [Convert]::ToBase64String($bytes)"`) do set "XAE_SECRET_KEY=%%A"
  if not defined XAE_SECRET_KEY (
    echo Failed to generate a secure secret key.
    goto :fail
  )
  set "XAE_SECRET_KEY_GENERATED=1"
)

if not defined XAE_SECRET_KEY goto :fail

if not defined XAE_PORT call :find_free_port
if "%XAE_PORT%"=="" (
  echo No available port was found between 5000 and 5100.
  goto :fail
)
call :validate_runtime_values
if errorlevel 1 goto :fail

echo [4/7] Reconciling migration state...
set "DB_MIGRATION_STATE="
for /f "usebackq delims=" %%S in (`"%PY%" -m scripts.detect_legacy_db`) do set "DB_MIGRATION_STATE=%%S"
if not defined DB_MIGRATION_STATE goto :fail
if /i "%DB_MIGRATION_STATE%"=="STAMP_HEAD" (
  echo Legacy database schema detected without Alembic history. Stamping current revision...
  "%FLASK%" --app run.py db stamp head
  if errorlevel 1 goto :fail
)

if /i "%DB_MIGRATION_STATE%"=="STAMP_V1" (
  "%FLASK%" --app run.py db stamp 8b1f6d2a77c4
  if errorlevel 1 goto :fail
)

echo [5/7] Applying database migrations...
"%FLASK%" --app run.py db upgrade
if errorlevel 1 goto :fail

set "BOOTSTRAP_STATE="
for /f "usebackq delims=" %%S in (`"%PY%" -m scripts.detect_legacy_db --has-users`) do set "BOOTSTRAP_STATE=%%S"
if not defined BOOTSTRAP_STATE goto :fail
if /i "%BOOTSTRAP_STATE%"=="HAS_USERS" goto :credentials_ready
if defined XAE_ADMIN_PASSWORD goto :credentials_ready
call :resolve_current_user_sid
if not defined CURRENT_USER_SID goto :fail

if /i not "%XAE_ENV%"=="development" (
  echo XAE_ADMIN_PASSWORD is required on the first production launch.
  goto :fail
)
for /f "usebackq delims=" %%A in (`powershell -NoProfile -Command "$bytes = New-Object byte[] 24; [System.Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes); [Convert]::ToBase64String($bytes)"`) do set "XAE_ADMIN_PASSWORD=%%A"
if not defined XAE_ADMIN_PASSWORD goto :fail

if not exist "%BOOTSTRAP_FILE%" type nul > "%BOOTSTRAP_FILE%"
icacls "%BOOTSTRAP_FILE%" /inheritance:r /grant:r "*%CURRENT_USER_SID%:(R,W)" >nul
if errorlevel 1 goto :fail
powershell -NoProfile -Command "Set-Content -LiteralPath $env:BOOTSTRAP_FILE -Encoding ASCII -ErrorAction Stop -Value @('X Archive Explorer Bootstrap Credentials', ('Username=' + $env:XAE_ADMIN_USERNAME), ('Email=' + $env:XAE_ADMIN_EMAIL), ('Password=' + $env:XAE_ADMIN_PASSWORD))"
if errorlevel 1 goto :fail
:credentials_ready

echo.
echo Local bootstrap defaults:
echo   Username: %XAE_ADMIN_USERNAME%
echo   Email:    %XAE_ADMIN_EMAIL%
echo   Password: use the one set at first launch
if defined XAE_SECRET_KEY_GENERATED (
  echo   Secret key was generated automatically for this development run.
)
if exist "%BOOTSTRAP_FILE%" (
  echo   Initial generated password, if still in use:
  echo   %BOOTSTRAP_FILE%
)
echo If login fails on an existing database, run:
echo   flask --app run.py reset-user-password --identity %XAE_ADMIN_EMAIL% --password ^<new-password^>
echo.

if not "%XAE_BROWSER_HOST::=%"=="%XAE_BROWSER_HOST%" set "XAE_BROWSER_HOST=[%XAE_BROWSER_HOST%]"
set "XAE_LISTEN_HOST=%XAE_HOST%"
if not "%XAE_HOST::=%"=="%XAE_HOST%" set "XAE_LISTEN_HOST=[%XAE_HOST%]"

echo [6/7] Opening browser...
set "APP_URL=http://%XAE_BROWSER_HOST%:%XAE_PORT%/"
if /i not "%XAE_OPEN_BROWSER%"=="false" start "" /b powershell -NoProfile -Command "Start-Sleep -Seconds 2; Start-Process $env:APP_URL"

echo [7/7] Starting X Archive Explorer on port %XAE_PORT% with Waitress...
echo URL: %APP_URL%
"%PY%" -m waitress "--listen=%XAE_LISTEN_HOST%:%XAE_PORT%" run:app
goto :eof

:find_free_port
for /f "usebackq delims=" %%P in (`powershell -NoProfile -Command "foreach($port in 5000..5100){$listener=[Net.Sockets.TcpListener]::new([Net.IPAddress]::Loopback,$port); try{$listener.Start(); $port; break}catch{}finally{$listener.Stop()}}"`) do set "XAE_PORT=%%P"
exit /b 0

:resolve_current_user_sid
set "CURRENT_USER_SID="
for /f "usebackq tokens=2 delims=," %%S in (`whoami /user /fo csv /nh`) do set "CURRENT_USER_SID=%%~S"
exit /b 0

:validate_runtime_values
call :validate_hostname_env XAE_HOST
if errorlevel 1 (
  echo Invalid XAE_HOST value.
  echo Please set XAE_HOST to a valid IP address or hostname.
  exit /b 1
)

call :validate_hostname_env XAE_BROWSER_HOST
if errorlevel 1 (
  echo Invalid XAE_BROWSER_HOST value.
  echo Please set XAE_BROWSER_HOST to a valid IP address or hostname.
  goto :fail
)

set "XAE_PORT_VALID="
for /f "usebackq delims=" %%V in (`powershell -NoProfile -Command "$p=0; $ok=[int]::TryParse($env:XAE_PORT,[ref]$p) -and $p -ge 1 -and $p -le 65535; if($ok){'1'}else{'0'}"`) do set "XAE_PORT_VALID=%%V"
if not "%XAE_PORT_VALID%"=="1" (
  echo Invalid XAE_PORT value.
  echo Please set XAE_PORT to an integer between 1 and 65535.
  exit /b 1
)
exit /b 0

:validate_hostname_env
set "VALIDATE_ENV_NAME=%~1"
set "HOST_VALID=0"
for /f "usebackq delims=" %%V in (`powershell -NoProfile -Command "$h=[Environment]::GetEnvironmentVariable($env:VALIDATE_ENV_NAME); $ok=$false; $ip=[System.Net.IPAddress]::None; if([System.Net.IPAddress]::TryParse($h,[ref]$ip)){ $ok=$true } elseif($h -eq 'localhost'){ $ok=$true } elseif($h -match '^[A-Za-z0-9]([A-Za-z0-9.-]{0,251}[A-Za-z0-9])?$'){ $ok=$true }; if($ok){'1'}else{'0'}"`) do set "HOST_VALID=%%V"
if "%HOST_VALID%"=="1" exit /b 0
exit /b 1

:fail
echo Startup failed.
pause
exit /b 1
