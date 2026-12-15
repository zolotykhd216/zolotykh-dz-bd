@echo off
setlocal
set "LC_ALL=C"
set "LANGUAGE=en"
if not defined PSQL_EXE set "PSQL_EXE=psql.exe"
"%PSQL_EXE%" %*
exit /b %ERRORLEVEL%
