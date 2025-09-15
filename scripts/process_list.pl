#!/usr/bin/env perl
use strict;
use warnings;
use POSIX qw(strftime);

print "=== Process List ===\n";
print "Generated: " . strftime("%Y-%m-%d %H:%M:%S", localtime) . "\n\n";

if ($^O eq 'MSWin32') {
    print "Windows processes (top 10 by memory):\n";
    print `tasklist /fo csv | findstr /v "Image" | sort | head -10`;
    
    print "\nWindows services status:\n";
    print `sc query state= all | findstr "SERVICE_NAME\\|STATE" | head -20`;
    
} else {
    print "Unix/Linux processes (top 10 by CPU):\n";
    print `ps aux --sort=-%cpu | head -11`;
    
    print "\nMemory usage:\n";
    print `ps aux --sort=-%mem | head -6`;
    
    print "\nSystem load:\n";
    print `uptime`;
    
    print "\nActive network connections:\n";
    print `netstat -tuln 2>/dev/null | head -10 || ss -tuln 2>/dev/null | head -10 || echo "Network tools not available"`;
}

print "\nCurrent Perl process info:\n";
print "PID: $$\n";
print "PPID: " . getppid() . "\n" if defined(&getppid);
print "User: " . getpwuid($<) . "\n" if defined(&getpwuid);

print "\nProcess list completed!\n";
