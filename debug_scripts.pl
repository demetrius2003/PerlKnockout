#!/usr/bin/env perl
use strict;
use warnings;
use File::Spec;

print "=== Script Execution Debug ===\n";

my $scripts_dir = './scripts';
my $test_script = './scripts/example.pl';

print "Scripts directory: $scripts_dir\n";
print "Scripts directory exists: " . (-d $scripts_dir ? "YES" : "NO") . "\n";

print "\nTest script: $test_script\n";
print "Test script exists: " . (-f $test_script ? "YES" : "NO") . "\n";
print "Test script readable: " . (-r $test_script ? "YES" : "NO") . "\n";

if ($^O eq 'MSWin32') {
    print "Running on Windows - using perl explicitly\n";
    print "Command would be: perl \"$test_script\"\n";
} else {
    print "Running on Unix/Linux\n";
    print "Script executable: " . (-x $test_script ? "YES" : "NO") . "\n";
}

print "\nAbsolute paths:\n";
print "Abs scripts dir: " . File::Spec->rel2abs($scripts_dir) . "\n";
print "Abs test script: " . File::Spec->rel2abs($test_script) . "\n";

print "\nTrying to execute test script:\n";
my $cmd = ($^O eq 'MSWin32') ? "perl \"$test_script\"" : "\"$test_script\"";
print "Command: $cmd\n";

my $output = `$cmd 2>&1`;
my $exit_code = $? >> 8;

print "Exit code: $exit_code\n";
print "Output:\n$output\n";

print "\nScript listing in $scripts_dir:\n";
opendir(my $dh, $scripts_dir) or die "Cannot open scripts directory: $!";
while (my $file = readdir($dh)) {
    next if $file =~ /^\.\.?$/;
    my $path = "$scripts_dir/$file";
    my $type = -d $path ? "[DIR]" : "[FILE]";
    my $readable = -r $path ? "R" : "-";
    my $executable = -x $path ? "X" : "-";
    printf "%-8s %s%s %-30s\n", $type, $readable, $executable, $file;
}
closedir($dh);

print "\nDebug completed!\n";
