@echo off
REM Chay ung dung tren may (Windows). Can: JDK 21 tro len, PostgreSQL, CSDL "hotelcore" da tao (de TRONG).
REM Cach dung:  scripts\chay-local.cmd  mat_khau_postgres  [demo ^| team]
REM   demo = du lieu mau nho (mac dinh);  team = du lieu cua nhom (10.000 phieu dat)
if "%~1"=="" (
  echo Cach dung: scripts\chay-local.cmd mat_khau_postgres [demo^|team]
  exit /b 1
)
set DB_PASSWORD=%~1
if not "%~2"=="" set SEED_PROFILE=%~2
cd /d "%~dp0..\backend"
if exist mvnw.cmd (
  call mvnw.cmd spring-boot:run
) else (
  call mvn spring-boot:run
)
