@echo off
echo Starting Perl Shell on port 5000...
echo The application will be available at: http://localhost:5000
echo Press Ctrl+C to stop the server
echo.
set PORT=5000
perl app.pl daemon
