#!/bin/sh
set -eu
exec perl -0 -e '
    my ($major, $minor, $patch) = shift(@ARGV) =~ /^(\d+)\.(\d+)\.(\d+)$/ or die "expected a version like 1.2.3\n";
    my $level = 0;
    my $requested;
    while (my $message = <STDIN>) {
        chomp $message;
        $message =~ s/\A\s+//;
        $requested //= $1 if $message =~ /^Release-As:[ \t]*(.*?)\s*$/mi;
        my ($type, $breaking) = $message =~ /\A(\w+)(?:\([^)\n]*\))?(!?): \S/ or next;
        my $commit_level = $breaking || $message =~ /^BREAKING[ -]CHANGE: /m ? 3 : lc $type eq "feat" ? 2 : $type =~ /\A(?:fix|perf)\z/i ? 1 : 0;
        $level = $commit_level if $commit_level > $level;
    }
    if (defined $requested) {
        my @requested_parts = $requested =~ /^(\d+)\.(\d+)\.(\d+)$/ or die "Release-As needs a version like 1.2.3, not \"$requested\"\n";
        my $order = $requested_parts[0] <=> $major || $requested_parts[1] <=> $minor || $requested_parts[2] <=> $patch;
        die "Release-As $requested must be later than $major.$minor.$patch\n" if $order <= 0;
        print "$requested\n";
        exit;
    }
    exit if $level == 0;
    $level = 2 if $level == 3 && $major == 0;
    ($major, $minor, $patch) = $level == 3 ? ($major + 1, 0, 0) : $level == 2 ? ($major, $minor + 1, 0) : ($major, $minor, $patch + 1);
    print "$major.$minor.$patch\n";
' "$1"
