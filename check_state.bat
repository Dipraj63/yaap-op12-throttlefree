@echo off
REM =====================================================================
REM check_state.bat - verify OnePlus 12 (waffle) YAAP build is
REM                   throttle-free + has GApps (Windows cmd version)
REM Usage:  put next to adb.exe (platform-tools) and run:  check_state.bat
REM =====================================================================
setlocal enabledelayedexpansion

set "PATH=%PATH%;%~dp0"
set FAIL=0

adb devices | findstr /r /c:"device$" >nul
if errorlevel 1 goto NODEV

adb root >nul 2>&1

echo == 1. Build identity (informational) ==
set "ID="
for /f "delims=" %%i in ('adb shell getprop ro.build.display.id') do set "ID=%%i"
set "DEV="
for /f "delims=" %%i in ('adb shell getprop ro.product.device') do set "DEV=%%i"
set "MODEL="
for /f "delims=" %%i in ('adb shell getprop ro.product.model') do set "MODEL=%%i"
set "PROD="
for /f "delims=" %%i in ('adb shell getprop ro.build.product') do set "PROD=%%i"
set "BDATE="
for /f "delims=" %%i in ('adb shell getprop ro.build.date') do set "BDATE=%%i"
set "BTYPE="
for /f "delims=" %%i in ('adb shell getprop ro.build.type') do set "BTYPE=%%i"
echo    display.id = %ID%
echo    device     = %DEV%
echo    model      = %MODEL%
echo    build.prod = %PROD%
echo    build.date = %BDATE%
echo    build.type = %BTYPE%
echo %DEV% %MODEL% %PROD% | findstr /i "waffle OP595 pineapple" >nul
set "RC=%errorlevel%"
if %RC%==0 call :ok "device is OnePlus 12 - waffle / OP595DL1"
if not %RC%==0 call :bad "device is not recognized as waffle: %DEV%"

echo == 2. GApps present ==
adb shell "pm list packages" | findstr /i "package:com.google.android.gms" >nul
set "RC=%errorlevel%"
if %RC%==0 call :ok "com.google.android.gms installed"
if not %RC%==0 call :bad "com.google.android.gms MISSING"
adb shell "pm list packages" | findstr /i "package:com.android.vending" >nul
set "RC=%errorlevel%"
if %RC%==0 call :ok "com.android.vending - Play Store - installed"
if not %RC%==0 call :bad "com.android.vending MISSING"

echo == 3. Thermal trips - must all be 120000 or higher ==
set LOWT=0
for /f "delims=" %%t in ('adb shell "cat /sys/class/thermal/thermal_zone*/trip_point_*_temp 2>/dev/null"') do (
  set "v=%%t"
  set "v=!v: =!"
  echo !v! | findstr /r "^[0-9][0-9]*$" >nul
  set "RC=!errorlevel!"
  if !RC!==0 (
    if !v! GEQ 20000 if !v! LSS 120000 (
      echo    [FAIL] low thermal trip found: !v!
      set /a LOWT+=1
    )
  )
)
if !LOWT!==0 call :ok "no thermal trip between 20 C and 120 C"
if not !LOWT!==0 call :bad "!LOWT! low thermal trips found - throttling active"

echo == 4. CPU frequency not capped ==
set CAPPED=0
for /f "tokens=1,2,3" %%a in ('adb shell "for p in /sys/devices/system/cpu/cpufreq/policy0 /sys/devices/system/cpu/cpufreq/policy2 /sys/devices/system/cpu/cpufreq/policy5 /sys/devices/system/cpu/cpufreq/policy7; do echo $p $(cat $p/scaling_max_freq) $(cat $p/cpuinfo_max_freq); done"') do (
  if "%%b"=="%%c" (
    echo    [ OK ] %%a max=%%b hwmax=%%c
  ) else (
    echo    [FAIL] %%a CAPPED max=%%b hwmax=%%c
    set /a CAPPED+=1
  )
)
if !CAPPED!==0 call :ok "all clusters max == hwmax"
if not !CAPPED!==0 call :bad "!CAPPED! capped cluster"

echo == 5. QTI thermal HAL absent ==
adb shell "ls /vendor/bin/hw /system/bin/hw 2>/dev/null" | findstr /i "thermal-service" >nul
set "RC=%errorlevel%"
if %RC%==0 call :bad "vendor thermal HAL binary still present"
if not %RC%==0 call :ok "no thermal HAL binary in /vendor/bin/hw"

echo == 6. Thermal status ==
set "TS="
for /f "delims=" %%s in ('adb shell dumpsys thermalservice ^| findstr /i "Thermal Status"') do set "TS=%%s"
echo    %TS%
echo %TS% | findstr /i "Thermal Status: 0" >nul
set "RC=%errorlevel%"
if %RC%==0 call :ok "thermal status 0 NONE - nothing throttling"
if not %RC%==0 echo    [info] thermal status is not 0 right now - check under load

echo.
if %FAIL%==0 goto ALLOK
echo ==== %FAIL% CHECK(S) FAILED ====
endlocal & exit /b 1

:ALLOK
echo ==== ALL CHECKS PASSED ====
endlocal & exit /b 0

:bad
echo    [FAIL] %~1
set /a FAIL+=1
exit /b 0

:ok
echo    [ OK ] %~1
exit /b 0

:NODEV
echo No device found by adb. Connect phone, enable USB debugging, accept prompt.
endlocal & exit /b 1
