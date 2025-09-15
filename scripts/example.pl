#!/usr/bin/env perl
use strict;
use warnings;
use POSIX qw(strftime);

# Example script for demonstration
print "=== Perl Script Execution Demo ===\n";
print "Current time: " . strftime("%Y-%m-%d %H:%M:%S", localtime) . "\n";
print "Script arguments: " . join(", ", @ARGV) . "\n" if @ARGV;
print "Perl version: $]\n";
print "Operating system: $^O\n";

# Show current directory contents
print "\nCurrent directory contents:\n";
opendir(my $dh, '.') or die "Cannot open current directory: $!";
my @files = grep { $_ !~ /^\.\.?$/ } readdir($dh);
closedir($dh);

foreach my $file (sort @files) {
    my $type = -d $file ? "[DIR]" : "[FILE]";
    my $size = -f $file ? -s $file : 0;
    printf "%-8s %-30s %10d bytes\n", $type, $file, $size;
}

print "\nScript completed successfully!\n";
