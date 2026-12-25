#!/usr/bin/env perl
# Erzeugt aus den Quellen von Empires of Revelation:
#   assets/scar/eor/eor_data.scar       Werte der Einheiten, Gebäude und Stufen
#   assets/scar/eor/eor_missions.scar   Aufstellung und Ziele der Einsätze
#   assets/locdb/eor_de.csv, eor_en.csv Texte (Vorlage, Nummer = Textkennung)
# Aufruf aus dem Repo:  perl tools/generate.pl [Ordner des Hauptprojekts]
# Die erzeugten Dateien nicht von Hand ändern.
use strict;
use warnings;
use FindBin;
my $mod  = "$FindBin::Bin/..";
my $repo = shift || "$FindBin::Bin/../../empires-of-revelation";
sub slurp { open my $f, '<', $_[0] or die "$_[0]: $!"; local $/; my $t = <$f>; $t =~ s/\r//g; $t }
sub spew { open my $f, '>', $_[0] or die "$_[0]: $!"; binmode $f; print $f $_[1]; close $f }

my %num = ('BuildingKind' => 1);
sub cost { my @c = map { s/\s//gr } split /,/, $_[0]; "{food=$c[0], wood=$c[1], gold=$c[2], stone=$c[3]}" }
sub snake { my $s = $_[0]; $s =~ s/([a-z])([A-Z])/$1_$2/g; lc $s }

# --- Einheiten und Gebäude aus catalog.rs ---
my $cat = slurp("$repo/sim/src/catalog.rs");
my (%unit, @unit, %building, @building);
my ($units) = $cat =~ /static UNITS:.*?= \[(.*?)\n\];/s or die 'UNITS';
for my $e (split /\n    UnitStats \{/, $units) {
    $e =~ /unit\(\s*"(\w+)",\s*\[([^\]]+)\],\s*([\d.]+),\s*([\d.]+),\s*BuildingKind::(\w+)/s or next;
    my %u = (id => $1, cost => cost($2), hp => $3 + 0, at => snake($5), time => 20, age => 1);
    $u{time} = $1 + 0 if $e =~ /train_time: ([\d.]+)/;
    $u{age}  = $1 if $e =~ /min_age: (\d)/;
    $unit{$u{id}} = \%u; push @unit, \%u;
}
@unit == 15 or die 'Erwartet: 15 Einheiten, gefunden: ' . @unit;
my ($blds) = $cat =~ /static BUILDINGS:.*?= \[(.*?)\n\];/s or die 'BUILDINGS';
while ($blds =~ /((?:BuildingStats \{(?:(?!\.\.building).)*?\.\.)?)building\(\s*"(\w+)",\s*\[([^\]]+)\],\s*([\d.]+),\s*\((\d+), (\d+)\),\s*([\d.]+)/gs) {
    my ($pre, @v) = ($1, $2, $3, $4, $5, $6, $7);
    my %b = (id => $v[0], cost => cost($v[1]), hp => $v[2] + 0, w => $v[3], d => $v[4], time => $v[5] + 0, age => 1);
    $b{age} = $1 if $pre =~ /min_age: (\d)/;
    $building{$b{id}} = \%b; push @building, \%b;
}
@building == 20 or die 'Erwartet: 20 Gebäude, gefunden: ' . @building;
my ($ages) = $cat =~ /AGE_UP_COST: \[Cost; 3\] = \[(.*?)\];/ or die 'AGE_UP_COST';
my @ages = $ages =~ /\[([^\]]+)\]/g;
my ($stock) = $cat =~ /START_STOCK: Cost = \[([^\]]+)\]/ or die;
my ($folk)  = $cat =~ /START_VILLAGERS: usize = (\d+)/ or die;
my ($aget)  = $cat =~ /AGE_UP_TIME: f32 = ([\d.]+)/ or die;
my ($seconds) = $cat =~ /\[(14\., [^\]]+)\]\[self as usize\]/ or die 'training_seconds';
my @retinue_time = map { $_ + 0 } split /,\s*/, $seconds;
my ($gm) = $cat =~ /gather_multiplier.*?match self \{(.*?)\n        \}/s or die;
my @gather = $gm =~ /=> \[([^\]]+)\]/g;

# --- Stufen aus lines.rs ---
my $lines = slurp("$repo/sim/src/lines.rs");
my %stage;
while ($lines =~ /static (\w+): \[Stage; \d\] = \[(.*?)\];/gs) {
    my ($line, $body) = (lc $1, $2);
    while ($body =~ /(base|step)\((.*?)\)/gs) {
        my ($k, @a) = ($1, map { s/^\s+|\s+$//gr } split /,/, $2);
        my %s = (age => $a[0], hp => $a[1] + 0, attack => $a[2] + 0, wood => 0, gold => 0, time => 0);
        @s{qw(wood gold time)} = map { $_ + 0 } @a[3 .. 5] if $k eq 'step';
        ($s{name}) = $a[-1] =~ /"(\w+)"/ or next;
        push @{ $stage{$line} }, \%s;
    }
}
keys %stage == 15 or die 'Erwartet: 15 Linien, gefunden: ' . keys %stage;

# --- Namen ---
my (%de, %en);
for (split /\n/, slurp("$repo/game/i18n/names.csv")) {
    my @c = split /,/; next if $c[0] eq 'key'; ($de{$c[0]}, $en{$c[0]}) = @c[1, 5];
}
sub po { my %h; my $t = slurp("$repo/game/i18n/$_[0].po"); $h{$1} = $2 while $t =~ /msgid "((?:[^"\\]|\\.)+)"\nmsgstr "((?:[^"\\]|\\.)*)"/g; \%h }
my ($pd, $pe) = (po('de'), po('en'));

# --- Zuordnung zu den Bauplänen in AoE4 (Namen: aoe4world/data) ---
my @civ = qw(eng fre hre byz);
# Linie => [Rumpf des Bauplans, Stufen in AoE4, Völker]. NN = Stufe, CC = Volk.
my @map = (
    [villager => 'unit_villager_1_CC', [1], \@civ],
    # England beginnt in AoE4 mit Stufe 2, Stufe 1 gibt es dort nicht.
    [spearman => 'unit_spearman_NN_CC', [2 .. 4], ['eng']],
    [spearman => 'unit_spearman_NN_CC', [1 .. 4], [qw(fre hre byz)]],
    [archer   => 'unit_archer_NN_CC', [2 .. 4], [qw(eng fre hre byz)]],
    [horseman => 'unit_horseman_NN_CC', [2 .. 4], \@civ],
    [man_at_arms => 'unit_manatarms_NN_CC', [2 .. 4], [qw(eng hre)]],
    [man_at_arms => 'unit_manatarms_NN_CC', [3, 4], ['fre']],
    [crossbowman => 'unit_crossbowman_NN_CC', [3, 4], \@civ],
    [knight => 'unit_knight_NN_CC', [3, 4], [qw(eng hre byz)]],
    [hand_cannoneer => 'unit_handcannon_NN_CC', [4], \@civ],
    [ram => 'unit_workshop_ram_3_CC', [3], [qw(eng fre hre)]],
    [mangonel => 'unit_mangonel_3_CC', [3], \@civ],
    [trebuchet => 'unit_trebuchet_4_cw_CC', [4], \@civ],
    # Truppe des Volkes: In AoE4 gibt es je Bauplan nur einen Namen.
    [yeoman => 'unit_archer_NN_CC', [3, 4], ['eng']],
    [ordonnance => 'unit_knight_NN_CC', [3, 4], ['fre']],
    [landsknecht => 'unit_landsknecht_NN_CC', [3, 4], ['hre']],
    [varangian => 'unit_manatarms_NN_CC', [3, 4], ['byz']],
);
my (%byciv, %taken);
for my $m (reverse @map) {
    my ($line, $tpl, $ns, $cs) = @$m;
    for my $c (@$cs) {
        for my $n (reverse @$ns) {
            (my $bp = $tpl) =~ s/NN/$n/; $bp =~ s/CC/$c/;
            next if $taken{$bp}++;
            my ($s) = grep { $_->{name} =~ /_$n$/ } @{ $stage{$line} } or die "$line $n";
            unshift @{ $byciv{$c} }, { bp => $bp, line => $line, n => $n, s => $s };
        }
    }
}
# Stufenforschung in AoE4 (aoe4world/data, upgrades/*.json). Ohne Eintrag gibt es die Stufe ohne Forschung.
my %up = (
    spearman => { fre => [2, 3, 4], hre => [2, 3, 4], eng => [qw(3_eng 4_eng)], byz => [qw(2_byz 3_byz 4_byz)] },
    archer => { fre => [3, 4], hre => [3, 4], byz => [3, 4], eng => [qw(3_eng 4_eng)] },
    horseman => { map { $_ => [3, 4] } @civ },
    manatarms => { eng => [qw(2_eng 3_eng 4_eng)], hre => [qw(3_hre 4_hre)], fre => [4], byz => ['4_byz'] },
    crossbowman => { eng => [4], hre => [4], byz => [4], fre => ['4_fre'] },
    knight => { eng => [4], hre => [4], fre => [qw(3_fre 4_fre)], byz => ['4_byz'] },
    landsknecht => { hre => ['4_hre'] },
);
my @bmap = (
    [town_center => 'building_town_center_CC'], [town_center => 'building_town_center_capital_CC'],
    [house => 'building_house_control_CC'], [mill => 'building_econ_food_control_CC'],
    [lumber_camp => 'building_econ_wood_control_CC'], [mining_camp => 'building_econ_mining_camp_control_CC'],
    [farm => 'building_resource_farm_CC'], [barracks => 'building_unit_infantry_control_CC'],
    [archery_range => 'building_unit_ranged_control_CC'], [stable => 'building_unit_cavalry_control_CC'],
    [blacksmith => 'building_tech_unit_infantry_control_CC'], [siege_workshop => 'building_unit_siege_control_CC'],
    [tower => 'building_defense_outpost_CC'], [wall => 'building_defense_wall_CC'],
    [gate => 'building_defense_wall_gate_CC'], [castle => 'building_defense_keep_CC'],
    [university => 'building_tech_university_control_CC'], [palisade => 'building_defense_palisade_CC'],
);

# --- Texte: feste Nummern, neue Zeilen nur hinten anfügen ---
my (@loc, %loc);
sub loc { my ($key, $d, $e) = @_; die "Text doppelt: $key" if $loc{$key}; push @loc, [$key, $d, $e]; $loc{$key} = @loc + 10; }
loc("name.$_", $de{$_}, $en{$_}) for map { (split /,/)[0] } grep { !/^key,/ } split /\n/, slurp("$repo/game/i18n/names.csv");
for (split /\n/, slurp("$mod/tools/texts.csv")) {
    next if /^\s*(#|$)/; my ($k, $d, $e) = split /;/, $_, 3; die "texts.csv: $_" unless defined $e;
    loc("ui.$k", $d, $e);
}
for my $n (1 .. 6) {
    loc("mission.$n", $pd->{"campaign.title.$n"} // die("Titel $n"), $pe->{"campaign.title.$n"});
    loc("officer.$n", $pd->{"campaign.officer.$n"} // die("Name $n"), $pe->{"campaign.officer.$n"});
}
sub name { my ($n, $k) = @_; $n->{$k} // $n->{ $k . '_1' } // die "Name $k" }
sub fill { my ($t, $n) = @_; $t =~ s/\{(\w+)\}/name($n, $1)/ge; $t }
for my $n (1 .. 7) {
    my $k = "campaign.intro.$n"; die $k unless $pd->{$k};
    s{\\"}{"}g for my ($d, $e) = ($pd->{$k}, $pe->{$k});
    loc("intro.$n", $d, $e);
}
for my $g (qw(white_line stake_arrived house_inner house_outer gate_broken gathering center_north center_south destroy_enemy_town)) {
    my $k = "campaign.goal.$g"; die $k unless $pd->{$k};
    loc("goal.$g", fill($pd->{$k}, \%de), fill($pe->{$k}, \%en));
}
sub csv { my $t = shift; $t =~ s/"/""/g; $t =~ /[",]/ ? "\"$t\"" : $t }
for my $l ([de => 1], [en => 2]) {
    my $o = "ID,Pipeline,PipelineStage,Notes,TranslationNotes,Tags,Text\r\n";
    $o .= ($_ + 11) . ",,,," . csv($loc[$_][0]) . ",," . csv($loc[$_][ $l->[1] ]) . "\r\n" for 0 .. $#loc;
    spew("$mod/assets/locdb/eor_$l->[0].csv", "\xEF\xBB\xBF$o");
}

# --- eor_data.scar ---
my $o = "-- Erzeugt von tools/generate.pl aus sim/src und game/i18n. Nicht von Hand ändern.\n\nEOR_TEXT = {\n";
$o .= sprintf("\t[\"%s\"] = %d,\n", $_, $loc{$_}) for map { $_->[0] } @loc;
$o .= "}\n\nEOR_START = {stock = " . cost($stock) . ", villagers = $folk}\n";
$o .= "EOR_AGE_UP = {time = " . ($aget + 0) . ", cost = {" . join(', ', map { cost($_) } @ages) . "}}\n\n";
$o .= "-- Werte je Linie: Kosten und Ausbildungszeit aus catalog.rs, Stammgebäude, Zeitalter.\nEOR_LINES = {\n";
$o .= "\t$_->{id} = {cost = $_->{cost}, time = $_->{time}, at = \"$_->{at}\", age = $_->{age}},\n" for @unit;
$o .= "}\n\n-- Je Volk die Baupläne in AoE4 mit Name und Lebenspunkten unserer Stufe.\nEOR_UNITS = {\n";
for my $c (@civ) {
    $o .= "\t$c = {\n";
    for (@{ $byciv{$c} }) {
        my ($body, $n) = $_->{bp} =~ /^unit_(\w+?)_(\d)_/;
        my ($u) = grep { /^$n/ } @{ $up{$body}{$c} || [] };
        my $x = defined $u ? ", upgrade = \"upgrade_unit_${body}_$u\"" : "";
        $o .= "\t\t{bp = \"$_->{bp}\", line = \"$_->{line}\", stage = $_->{n}, name = \"name.$_->{s}{name}\", hp = $_->{s}{hp}$x},\n";
    }
    $o .= "\t},\n";
}
$o .= "}\n\n-- Stufenforschung: Kosten und Dauer je Linie und Zielstufe.\nEOR_STAGES = {\n";
for my $l (map { $_->{id} } @unit) {
    my @s = grep { $_->{time} } @{ $stage{$l} } or next;
    $o .= "\t$l = {" . join(', ', map { my ($n) = $_->{name} =~ /_(\d)$/; "[$n] = {wood = $_->{wood}, gold = $_->{gold}, time = $_->{time}}" } @s) . "},\n";
}
$o .= "}\n\nEOR_BUILDINGS = {\n";
for my $m (@bmap) {
    my $b = $building{ $m->[0] } or die $m->[0];
    $o .= "\t{key = \"$b->{id}\", bp = \"$m->[1]\", name = \"name.$b->{id}\", cost = $b->{cost}, hp = $b->{hp}, time = $b->{time}, age = $b->{age}},\n";
}
$o .= "}\n\n-- Volksvorteil beim Sammeln und Ausbildungszeit der gemeinsamen Truppe.\nEOR_REALMS = {\n";
my @ret = ([archer => 'yeoman'], [knight => 'ordonnance'], [spearman => 'landsknecht'], [man_at_arms => 'varangian']);
for my $i (0 .. 3) {
    my @g = map { $_ + 0 } split /,\s*/, $gather[$i];
    $o .= "\t$civ[$i] = {food = $g[0], wood = $g[1], gold = $g[2], stone = $g[3], fast = \"$ret[$i][0]\", fast_time = $retinue_time[$i], retinue = \"$ret[$i][1]\"},\n";
}
$o .= "}\n";
spew("$mod/assets/scar/eor/eor_data.scar", $o);

# --- eor_missions.scar ---
my %area; my $dir = "$repo/sim/src/campaign"; my $m = '';
my %seen;
for my $f (qw(mod valley market pass gardens)) {
    my $t = slurp("$dir/$f.rs");
    $area{$1} = "{x = $2, z = $3, dx = $4, dz = $5}" while $t =~ /const (\w+): Area = Area \{\s*x: (\d+),\s*z: (\d+),\s*dx: (\d+),\s*dz: (\d+),?\s*\}/g;
    while ($t =~ /const (\w+): Area = Area::at\((\d+), (\d+)\)/g) { $area{$1} = "{x = $2, z = $3, dx = 4, dz = 4}" }
}
my %ckey = (England => 'eng', France => 'fre', HolyRomanEmpire => 'hre', Byzantium => 'byz');
for my $f (qw(valley market groves pass heights gardens)) {
    my ($t) = slurp("$dir/$f.rs") =~ /pub const FILE: Mission = Mission \{(.*?)\n\};/s or die $f;
    $t =~ s{//[^\n]*}{}g;
    my ($n)  = $t =~ /number: (\d)/;
    my @r    = $t =~ /Civ::(\w+)/g;
    my ($st) = $t =~ /starts: \[(.*?)\],/s;
    my @st   = ($st // '') =~ /\((\d+), (\d+)\)/g;
    my ($age) = $t =~ /age: (\d)/;
    my ($sup) = $t =~ /supplies: \[(\[.*?\])\],/s;
    $m .= "\t[$n] = {\n\t\trealms = {\"$ckey{$r[0]}\", \"$ckey{$r[1]}\"}, age = $age,\n";
    if (@st == 4 && $st[0]) {
        my @s = $sup =~ /\[([^\[\]]+)\]/g;
        my ($cx, $cz) = $t =~ /camera: \((\d+), (\d+)\)/;
        $m .= "\t\tfixed = true, starts = {{x = $st[0], z = $st[1]}, {x = $st[2], z = $st[3]}}, camera = {x = $cx, z = $cz},\n";
        $m .= "\t\tstock = {" . join(', ', map { cost($_) } @s) . "},\n\t\tbuildings = {\n";
        my ($b) = $t =~ /buildings: &\[(.*?)\n    \],/s;
        while ($b =~ /\((\d), B::(\w+), (\d+), (\d+)\)/g) {
            my ($s, $k, $x, $z) = ($1 + 1, snake($2), $3, $4);
            my $d = $building{$k} or die $k;
            # Mitte des Gebäudes statt der Kachelecke
            $m .= sprintf("\t\t\t{seat = %d, key = \"%s\", x = %g, z = %g},\n", $s, $k, $x + $d->{w} / 2, $z + $d->{d} / 2);
        }
        $m .= "\t\t},\n\t\ttroops = {\n";
        my ($u) = $t =~ /troops: &\[(.*?)\n    \],/s;
        $m .= sprintf("\t\t\t{seat = %d, line = \"%s\", count = %d, x = %d, z = %d},\n", $1 + 1, snake($2), $3, $4, $5)
            while $u =~ /\((\d), U::(\w+), (\d+), (\d+), (\d+)\)/g;
        $m .= "\t\t},\n";
    }
    $m .= "\t},\n";
}
my $a = join '', map { "\t$_ = $area{$_},\n" } sort keys %area;
spew("$mod/assets/scar/eor/eor_missions.scar",
    "-- Erzeugt von tools/generate.pl aus sim/src/campaign. Nicht von Hand ändern.\n"
  . "-- Meter wie in unseren Karten (192 x 192), x nach Osten, z nach Süden.\n\nEOR_AREAS = {\n$a}\n\nEOR_MISSIONS = {\n$m}\n");
printf "%d Texte, %d Einheiten-Baupläne, %d Gebäude-Baupläne je Volk, %d Gebiete\n", scalar @loc, scalar(map { @$_ } values %byciv), scalar @bmap, scalar keys %area;
