#!/usr/bin/env perl
use strict;
use warnings;
use POSIX qw(strftime);

print "=== System Information ===\n";
print "Date: " . strftime("%Y-%m-%d %H:%M:%S", localtime) . "\n";
print "OS: $^O\n";
print "Perl: $]\n";
print "PID: $$\n";
print "Current working directory: " . `pwd`;

if ($^O eq 'MSWin32') {
    print "\n=== Windows System Info ===\n";
    print `systeminfo | findstr /C:"OS Name" /C:"Total Physical Memory" /C:"Available Physical Memory"`;
} else {
    print "\n=== Unix/Linux System Info ===\n";
    print "Memory info:\n";
    print `free -h 2>/dev/null || echo "free command not available"`;
    print "\nDisk usage:\n";
    print `df -h . 2>/dev/null || echo "df command not available"`;
    print "\nUptime:\n";
    print `uptime 2>/dev/null || echo "uptime command not available"`;
}

print "\n=== Environment Variables ===\n";
foreach my $key (sort keys %ENV) {
    next if $key =~ /^(PATH|PWD|HOME|USER|USERNAME)$/;
    printf "%-20s = %s\n", $key, substr($ENV{$key}, 0, 50);
}

print "\nSystem info script completed!\n";
