# Liest Namen und Parameter der offiziellen SCAR-Funktionen aus der Doku, die
# mit dem Spiel installiert ist. Nichts daraus landet im Repo.
package ApiDoc;
use strict;
use warnings;
our $DEFAULT = 'C:/Program Files (x86)/Steam/steamapps/common/Age of Empires IV/scardocs';
sub load_ {
    my $dir = shift // $ENV{EOR_SCARDOCS} // $DEFAULT;
    open my $f, '<', "$dir/html/function_list.htm" or return;
    local $/; my $h = <$f>; my %api;
    while ($h =~ /<a name="([A-Za-z_]\w*)"><\/a>(.*?)(?=<a name="|\z)/gs) {
        my ($n, $d) = ($1, $2);
        $d =~ s/<[^>]+>//g; $d =~ s/&nbsp;|\xA0|\xC2/ /g; $d =~ s/&lt;/</g; $d =~ s/&gt;/>/g; $d =~ s/\s+/ /g;
        $d =~ /\Q$n\E\s*\(\s*(.*?)\s*\)\s/ or next;
        $api{$n} //= [ map { s/^\s+|\s+$//gr } split /,/, $1 ];
    }
    open my $c, '<', "$dir/api/Essence_Constants.api" or return;
    my %const = map { s/\s//gr => 1 } split /\n/, <$c>;
    return (\%api, \%const);
}
1;
