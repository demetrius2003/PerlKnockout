#!/usr/bin/env perl
use strict;
use warnings;
use File::Find;
use POSIX qw(strftime);

my $target_dir = $ARGV[0] || '.';

print "=== File Statistics for $target_dir ===\n";
print "Scan started: " . strftime("%Y-%m-%d %H:%M:%S", localtime) . "\n\n";

my %stats = (
    total_files => 0,
    total_dirs => 0,
    total_size => 0,
    extensions => {},
    largest_file => { name => '', size => 0 },
    newest_file => { name => '', time => 0 }
);

find(sub {
    return if $_ eq '.' || $_ eq '..';
    
    my $full_path = $File::Find::name;
    my @stat = stat($_) or return;
    
    if (-d $_) {
        $stats{total_dirs}++;
    } elsif (-f $_) {
        $stats{total_files}++;
        $stats{total_size} += $stat[7];
        
        # Track largest file
        if ($stat[7] > $stats{largest_file}{size}) {
            $stats{largest_file} = { name => $full_path, size => $stat[7] };
        }
        
        # Track newest file
        if ($stat[9] > $stats{newest_file}{time}) {
            $stats{newest_file} = { name => $full_path, time => $stat[9] };
        }
        
        # Track extensions
        if ($_ =~ /\.([^.]+)$/) {
            my $ext = lc($1);
            $stats{extensions}{$ext}++;
        } else {
            $stats{extensions}{'(no extension)'}++;
        }
    }
}, $target_dir);

# Print results
print "Files: $stats{total_files}\n";
print "Directories: $stats{total_dirs}\n";
print "Total size: " . format_bytes($stats{total_size}) . "\n\n";

if ($stats{largest_file}{name}) {
    print "Largest file: $stats{largest_file}{name} (" . format_bytes($stats{largest_file}{size}) . ")\n";
}

if ($stats{newest_file}{name}) {
    my $date = strftime("%Y-%m-%d %H:%M:%S", localtime($stats{newest_file}{time}));
    print "Newest file: $stats{newest_file}{name} ($date)\n\n";
}

print "File extensions:\n";
for my $ext (sort { $stats{extensions}{$b} <=> $stats{extensions}{$a} } keys %{$stats{extensions}}) {
    printf "  %-15s: %d files\n", $ext, $stats{extensions}{$ext};
}

sub format_bytes {
    my $bytes = shift;
    my @units = qw(B KB MB GB TB);
    my $unit = 0;
    
    while ($bytes >= 1024 && $unit < $#units) {
        $bytes /= 1024;
        $unit++;
    }
    
    return sprintf("%.2f %s", $bytes, $units[$unit]);
}

print "\nFile statistics completed!\n";
