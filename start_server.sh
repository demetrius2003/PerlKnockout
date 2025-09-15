#!/bin/bash
read -p "Enter port number (default 8080): " port
port=${port:-8080}

echo "Starting Perl Shell Web Application on port $port..."
echo ""
echo "The application will be available at: http://localhost:$port"
echo "Press Ctrl+C to stop the server"
echo ""

export PORT=$port
perl app.pl daemon
