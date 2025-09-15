#!/usr/bin/env perl
use strict;
use warnings;
use File::Copy;
use File::Path qw(make_path);
use POSIX qw(strftime);

my $source_dir = $ARGV[0] || '.';
my $backup_dir = $ARGV[1] || './backup_' . strftime("%Y%m%d_%H%M%S", localtime);

print "=== File Backup Utility ===\n";
print "Source: $source_dir\n";
print "Backup: $backup_dir\n";
print "Started: " . strftime("%Y-%m-%d %H:%M:%S", localtime) . "\n\n";

# Create backup directory
unless (-d $backup_dir) {
    make_path($backup_dir) or die "Cannot create backup directory: $!";
    print "Created backup directory: $backup_dir\n";
}

my $file_count = 0;
my $total_size = 0;

# Backup files
opendir(my $dh, $source_dir) or die "Cannot open source directory: $!";

while (my $file = readdir($dh)) {
    next if $file =~ /^\.\.?$/;
    
    my $source_path = "$source_dir/$file";
    my $backup_path = "$backup_dir/$file";
    
    if (-f $source_path) {
        if (copy($source_path, $backup_path)) {
            my $size = -s $source_path;
            $total_size += $size;
            $file_count++;
            printf "Copied: %-30s (%d bytes)\n", $file, $size;
        } else {
            warn "Failed to copy $file: $!\n";
        }
    } elsif (-d $source_path && $file ne 'backup_*') {
        print "Skipped directory: $file\n";
    }
}

closedir($dh);

print "\n=== Backup Summary ===\n";
print "Files copied: $file_count\n";
print "Total size: $total_size bytes\n";
print "Backup location: $backup_dir\n";
print "Completed: " . strftime("%Y-%m-%d %H:%M:%S", localtime) . "\n";

if ($file_count > 0) {
    print "\nBackup completed successfully!\n";
} else {
    print "\nNo files were backed up.\n";
}
