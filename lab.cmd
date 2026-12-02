@echo off
rem One entry point for ARM Lab on Windows (Command Prompt or PowerShell).
rem Runs the lab tools inside Docker. Usage: lab run hello
setlocal
cd /d "%~dp0"

set "CMD=%~1"
set "LAB=%~2"
if "%CMD%"=="" goto usage
if /i "%CMD%"=="help" goto usage
if /i "%CMD%"=="run" goto withlab
if /i "%CMD%"=="build" goto withlab
if /i "%CMD%"=="all" goto plain
if /i "%CMD%"=="list" goto plain
if /i "%CMD%"=="clean" goto plain
if /i "%CMD%"=="test" goto plain
if /i "%CMD%"=="shell" goto shell
if /i "%CMD%"=="rebuild" goto rebuild
echo Unknown command: %CMD%
goto usage

:withlab
set "MAKEARGS=%CMD%"
if not "%LAB%"=="" set "MAKEARGS=%CMD% LAB=%LAB%"
goto docker

:plain
set "MAKEARGS=%CMD%"
goto docker

:checkdocker
where docker >nul 2>nul || (echo Docker is not installed. See README.md, step 1. & exit /b 1)
docker info >nul 2>nul || (echo Docker is installed but not running. Start Docker Desktop and try again. & exit /b 1)
exit /b 0

:docker
call :checkdocker || exit /b 1
docker compose --progress quiet run --rm lab make %MAKEARGS%
exit /b %ERRORLEVEL%

:shell
call :checkdocker || exit /b 1
docker compose --progress quiet run --rm lab bash
exit /b %ERRORLEVEL%

:rebuild
call :checkdocker || exit /b 1
docker compose build --pull
exit /b %ERRORLEVEL%

:usage
echo Usage: lab ^<command^> [lab]
echo.
echo   test          check the setup: build and run labs\hello.s, compare the result
echo   run ^<lab^>     build labs\^<lab^>.s and start it in QEMU (default: hello)
echo   build ^<lab^>   assemble and link only; the ELF goes to build\^<lab^>.elf
echo   all           build every lab and report which ones fail
echo   list          list the labs in labs\
echo   clean         delete build\
echo   shell         open a shell with the toolchain
echo   rebuild       rebuild the Docker image
echo.
echo In QEMU, type "info registers" or "xp /4wx 0x20000000", then "quit".
exit /b 0
