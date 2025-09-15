@echo off
set /p port="Enter port number (default 8080): "
if "%port%"=="" set port=8080

echo Starting Perl Shell Web Application on port %port%...
echo.
echo The application will be available at: http://localhost:%port%
echo Press Ctrl+C to stop the server
echo.

set PORT=%port%
perl app.pl daemon
