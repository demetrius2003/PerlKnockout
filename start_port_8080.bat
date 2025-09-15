@echo off
echo Starting Perl Shell on port 8080...
echo The application will be available at: http://localhost:8080
echo Press Ctrl+C to stop the server
echo.
set PORT=8080
perl app.pl daemon
