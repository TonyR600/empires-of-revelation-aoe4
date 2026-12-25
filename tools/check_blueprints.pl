#!/usr/bin/env perl
# Vergleicht alle Bauplannamen des Mods mit der installierten Version von AoE4:
#   perl tools/check_blueprints.pl [Spielordner]
# Liest nur Dateinamen aus dem Archiv, packt nichts aus und ändert nichts.
use strict;
use warnings;
use FindBin;
my $game = shift // 'C:/Program Files (x86)/Steam/steamapps/common/Age of Empires IV';
open my $f, '<:raw', "$game/cardinal/archives/Attrib.sga" or die "Kein Spiel unter $game\n";
my ($rest, %have) = ('');
while (read $f, my $b, 1 << 22) {
    $b = $rest . $b;
    $have{$1} = 1 while $b =~ /([a-z][a-z0-9_]{5,80})\.rgd\b/g;
    $rest = substr $b, -100;
}
keys %have > 1000 or die "Archiv nicht lesbar, vielleicht hat ein Update das Format geändert\n";
my %want;
for my $file (glob "'$FindBin::Bin/../assets/scar/eor/*.scar'") {
    open my $s, '<', $file or die $file;
    while (<$s>) {
        while (/"((?:unit|building|upgrade|gaia)_\w+?)(_CC|_)?"/g) {
            my ($name, $open) = ($1, $2);
            $want{ $open ? "${name}_$_" : $name } = $file for $open ? qw(eng fre hre byz) : 1;
        }
        $want{$1} = $file while /"((?:dark|feudal|castle|imperial)_age)"/g;
    }
}
my @miss = grep { !$have{$_} } sort keys %want;
print "fehlt im Spiel: $_ ($want{$_})\n" for @miss;
printf "%d Baupläne geprüft, %d fehlen\n", scalar keys %want, scalar @miss;
exit(@miss ? 1 : 0);
