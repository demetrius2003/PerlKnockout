#!/usr/bin/env perl
use strict;
use warnings;

print "Hello from Perl script!\n";
print "Current time: " . localtime() . "\n";
print "Script arguments: " . join(", ", @ARGV) . "\n" if @ARGV;
print "Working directory: " . `cd` . "\n";
print "Test completed successfully!\n";
