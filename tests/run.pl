#!/usr/bin/env perl
# Prüft die Skripte ohne Spiel:  perl tests/run.pl
use strict;
use warnings;
no warnings 'once';
use FindBin;
require "$FindBin::Bin/engine.pl";
binmode STDOUT, ':raw';
our ($pass, $fail) = (0, 0);
*w = \%Engine::w; our %w;
sub ok { my ($c, $n) = @_; if ($c) { $pass++ } else { $fail++; print "FEHLER  $n\n" } }
sub is { my ($a, $b, $n) = @_; $a //= 'nil'; ok($a eq $b, "$n: $a statt $b") }
sub S { Engine::S($_[0]) }
sub start { Engine::reset_(@_); Engine::load_mod(); Engine::run(1.25) }
sub p { $w{players}[ $_[0] - 1 ] }
sub f { my $s = shift; Engine::field(Engine::seat($s), @_) }
sub eor { Engine::field($Lua::G{EOR}, @_) }
sub count { my ($p, $re) = @_; scalar grep { $_->{bp} =~ /$re/ } Engine::squads_of($p), Engine::entities_of($p) }
sub rich { my $p = shift; $p->{res}{$_} = 9000 for qw(food wood gold stone) }
sub building { my ($p, $bp, $dx) = @_; Engine::entity($p, "building_$bp" . "_$p->{civ}", $p->{x} + ($dx // 20), $p->{z}) }
sub shown { Engine::field($w{ui}{data}, $_[0]) }

my %tests = (
start => sub {
    start(['english', 1], ['french', 0], ['hre', 0], ['byzantine', 0]);
    for my $n (1 .. 4) {
        my $p = p($n);
        is(join('/', @{ $p->{res} }{qw(food wood gold stone)}), '200/200/100/50', "Startvorrat $n");
        is(count($p, 'unit_villager'), 6, "Dorfbewohner $n"); is(count($p, 'scout'), 0, "Späher $n"); is(count($p, 'sheep'), 2, "Herde $n");
        is((scalar grep { /landmark|wonder/ && $p->{avail}{$_} eq 'ITEM_REMOVED' } keys %{ $p->{avail} }), $n == 1 ? 8 : 7, "Wahrzeichen $n");
    }
    ok($w{open}, 'offene Karte'); is(eor('errors'), 0, 'Fehler im Protokoll'); is($w{module}, 'EOR', 'Modul');
    Engine::run(3);
    is(eor('selftest', 'wrong'), 0, 'Selbsttest Baupläne'); ok(eor('selftest', 'checked') > 140, 'Selbsttest Umfang');
    # Werte und Zeitalter der Einheiten und Gebäude bleiben die von AoE4
    is(join(' ', sort grep { /^Modif/ } keys %Engine::called), '', 'kein Eingriff in Werte');
    is(p(1)->{avail}{building_econ_market_control_eng}, 'ITEM_REMOVED', 'kein Markt'); is(p(1)->{avail}{building_defense_keep_eng} // '-', '-', 'Burg nach den Regeln von AoE4');
    is(p(2)->{avail}{unit_knight_2_fre} // '-', '-', 'Chevalier ab II wie in AoE4');
    is(p(1)->{ai} && p(2)->{ai}, 0, 'KI wartet auf die Wahl');
    ok(shown('start_show'), 'Startfenster offen'); Engine::click(p(1), 'free'); is(p(2)->{ai}, 1, 'KI spielt'); is(eor('mode'), 'free', 'freies Spiel');
    is(${ shown('start_show') }, 0, 'Startfenster zu');
},
unknown_realm => sub {
    start(['chinese', 1], ['english', 0]); Engine::click(p(1), 'free'); Engine::run(5);
    is(eor('errors'), 0, 'fremdes Volk ohne Fehler'); is(count(p(1), 'villager'), 7, 'fremdes Volk behält Start'); ok(!%{ p(1)->{avail} }, 'fremdes Volk ohne Sperren');
    start(['french_ha_01', 1], ['english', 0]); Engine::click(p(1), 'free'); Engine::run(5); is(eor('errors'), 0, 'Abwandlung ohne Fehler'); is(f(1, 'realm') // 'nil', 'nil', 'Abwandlung gilt als fremdes Volk');
},
ages => sub {
    start(['english', 1], ['french', 0]); Engine::click(p(1), 'free');
    Engine::click(p(1), 'age'); Engine::run(2); is(${ f(1, 'age_reserved') }, 1, 'Aufstieg vorgemerkt'); is(p(1)->{res}{food}, 200, 'noch nichts bezahlt');
    p(1)->{res}{food} = 450; p(1)->{res}{gold} = 210; Engine::run(2); is(p(1)->{res}{food}, 50, 'Aufstieg bezahlt'); is(f(1, 'age'), 1, 'läuft');
    Engine::run(57); is(f(1, 'age'), 1, 'noch nicht fertig'); Engine::run(4); is(f(1, 'age'), 2, 'Ringwall'); ok(p(1)->{up}{feudal_age}, 'AoE4-Zeitalter');
    is(f(1, 'score', 'age'), 1, 'Punkte Aufstieg');
},
production => sub {
    for my $free (0, 1) {
        start(['french', 1], ['english', 0]); $w{freequeue} = $free; Engine::click(p(1), 'free');
        my $b = building(p(1), 'unit_infantry_control'); Engine::run(2); rich(p(1)); $w{selected} = [$b]; Engine::run(1);
        ok(shown('prod1_show'), 'Speer wählbar'); is(${ shown('prod2_show') }, 0, 'Waffenknecht erst in III');
        Engine::click(p(1), 'order1'); Engine::run(3); is(p(1)->{res}{food}, 9000 - 79, "bezahlt (Spiel bucht " . ($free ? 'nicht ' : '') . 'selbst)');
        Engine::click(p(1), 'order1', 1); Engine::run(2); is(scalar @{ $b->{q} }, 4, 'nur vier passen in den Wohnraum'); is(Engine::field(Engine::seat(1), 'reserved', 1, 'line') // '', 'spearman', 'Rest vorgemerkt');
        building(p(1), 'house_control', 30); Engine::run(2); is(scalar @{ $b->{q} }, 6, 'nach dem Hausbau eingereiht');
        is(p(1)->{res}{food}, 9000 - 6 * 79, 'sechs bezahlt'); is(p(1)->{res}{wood}, 9000 - 6 * 33, 'Holz bezahlt');
    }
},
continuous => sub {
    start(['hre', 1], ['french', 0]); Engine::click(p(1), 'free'); my $b = building(p(1), 'unit_infantry_control'); building(p(1), 'house_control', 30 + $_) for 1 .. 3;
    Engine::run(2); rich(p(1)); $w{selected} = [$b]; Engine::click(p(1), 'loop1'); Engine::run(5); is(scalar @{ $b->{q} }, 2, 'höchstens eine im Voraus');
    Engine::run(60); ok(count(p(1), 'spearman') >= 3, 'läuft weiter'); Engine::click(p(1), 'pause'); my $n = count(p(1), 'spearman'); Engine::run(40); is(count(p(1), 'spearman'), $n + 2, 'angehalten: Bezahltes wird fertig');
    Engine::click(p(1), 'pause'); p(1)->{res}{food} = 10; Engine::run(5); is(scalar @{ $b->{q} }, 0, 'ohne Überschuss Ruhe'); rich(p(1)); Engine::click(p(1), 'loop1'); Engine::run(5); is(scalar @{ $b->{q} }, 0, 'ausgeschaltet');
    $b->{alive} = 0; Engine::click(p(1), 'loop1'); Engine::run(2); is(eor('errors'), 0, 'zerstörtes Gebäude');
},
reservation => sub {
    start(['french', 1], ['english', 0]); Engine::click(p(1), 'free'); my $b = building(p(1), 'unit_infantry_control'); Engine::run(2); $w{selected} = [$b];
    p(1)->{res}{food} = 10; Engine::click(p(1), 'order1', 1); Engine::run(1); is(Lua::len(Lua::get(Engine::seat(1), S('reserved'))), 5, 'fünf vorgemerkt');
    Engine::click(p(1), 'drop2'); is(Lua::len(Lua::get(Engine::seat(1), S('reserved'))), 4, 'eine gestrichen');
    p(1)->{res}{food} = 170; Engine::run(3); is(scalar @{ $b->{q} }, 2, 'bezahlt, was geht');
},
prefer => sub {
    start(['english', 1], ['french', 0]); Engine::click(p(1), 'free'); my $b = building(p(1), 'unit_infantry_control'); my $r = Engine::entity(p(1), 'building_unit_ranged_control_eng', p(1)->{x} + 30, p(1)->{z}); p(1)->{up}{feudal_age} = 1; Lua::set(Engine::seat(1), S('age'), 2);
    Engine::run(2); $_ = 0 for values %{ p(1)->{res} }; $w{selected} = [$b]; Engine::click(p(1), 'order1'); $w{selected} = [$r]; Engine::click(p(1), 'order1'); Engine::run(1);
    my $top = sub { Engine::field(Engine::seat(1), 'reserved', 1, 'line') }; is($top->(), 'spearman', 'Reihenfolge der Bestellung'); is(${ shown('res1_up') }, 0, 'oben gibt es nichts vorzuziehen'); is(${ shown('res2_up') }, 1, 'die zweite schon');
    Engine::click(p(1), 'prefer2'); is($top->(), 'archer', 'vorgezogen'); is(Lua::len(Lua::get(Engine::seat(1), S('reserved'))), 2, 'nichts verloren');
},
tiers => sub {
    start(['english', 1], ['french', 1]); Engine::click(p(1), 'free'); Engine::run(1); my $best = sub { my ($u) = Lua::call($Lua::G{EOR_Variant}, Engine::seat($_[0]), S($_[1])); ref $u ? P(Lua::get($u, S('bp'))) : 'nil' }; sub P { Engine::P($_[0]) }
    is($best->(1, 'man_at_arms'), 'unit_manatarms_1_eng', 'Sergent ab I'); is($best->(1, 'archer'), 'nil', 'Bogen erst ab II'); is($best->(2, 'ordonnance'), 'nil', 'noch kein Chevalier');
    Lua::set(Engine::seat($_), S('age'), 2) for 1, 2; is($best->(1, 'archer'), 'unit_archer_2_eng', 'Bogen in II'); is($best->(2, 'ordonnance'), 'unit_knight_2_fre', 'Chevalier in II');
    p(1)->{up}{upgrade_unit_archer_3_eng} = 1; is($best->(1, 'archer'), 'unit_archer_3_eng', 'Forschung macht Yeoman daraus'); is($best->(1, 'yeoman'), 'nil', 'nicht doppelt in der Leiste');
},
guide => sub {
    start(['english', 1], ['french', 0]); Engine::click(p(1), 'free'); Engine::run(1); is(${ shown('guide_show') }, 1, 'Aufbau sichtbar'); my $done = sub { shown('t_guide') =~ /:\d+ (\d+) (\d+)/; "$1/$2" };
    is($done->(), '0/11', 'nichts erledigt'); Engine::click(p(1), 'more_wood', 1); Engine::run(1); is($done->(), '1/11', 'Holz erledigt'); Engine::click(p(1), 'less_wood', 1); Engine::run(1); is($done->(), '1/11', 'bleibt abgehakt');
    building(p(1), 'house_control', 30); Engine::run(2); is($done->(), '2/11', 'ein Haus'); Engine::click(p(1), 'guide_close'); is(${ shown('guide_show') }, 0, 'geschlossen');
},
reinforce => sub {
    start(['english', 1], ['french', 0]); Engine::click(p(1), 'free'); my $b = building(p(1), 'unit_infantry_control'); Engine::run(2); rich(p(1)); $w{selected} = [$b];
    $w{chosen} = [ Engine::squad(p(1), 'unit_spearman_2_eng', 40, -30) ]; Engine::run(2); Engine::click(p(1), 'spot'); Engine::click(p(1), 'order1'); Engine::run(20);
    my ($s) = grep { $_->{to} && $_->{to}[0] == 40 && $_->{to}[1] == -30 } Engine::squads_of(p(1)); ok($s, 'Nachschub läuft zur Auswahl');
},
workers => sub {
    start(['french', 1], ['english', 0]); Engine::click(p(1), 'free'); Engine::run(2);
    Engine::click(p(1), 'more_wood', 1); is((scalar grep { ($_->{work} // '') eq 'wood' } Engine::squads_of(p(1))), 5, 'fünf auf Holz');
    Engine::click(p(1), 'more_gold', 1); is((scalar grep { ($_->{work} // '') eq 'gold' } Engine::squads_of(p(1))), 5, 'Untätige zuerst, dann vom Holz') ; Engine::click(p(1), 'less_gold'); is((scalar grep { ($_->{work} // '') eq 'gold' } Engine::squads_of(p(1))), 4, 'einer abgezogen');
    Engine::click(p(1), 'more_food'); is((scalar grep { ($_->{work} // '') eq 'food' } Engine::squads_of(p(1))), 1, 'Nahrung ohne die Schafe'); is(eor('errors'), 0, 'ohne Fehler');
    $w{barren} = 1; Engine::click(p(1), 'more_stone'); ok(shown('msg1_show'), 'kein Vorkommen gemeldet');
},
victory => sub {
    start(['english', 1], ['french', 0], ['hre', 1]); Engine::click(p(1), 'free'); Engine::run(5); ok(!$w{over}, 'läuft');
    $_->{alive} = 0 for grep { $_->{bp} =~ /town/ } Engine::entities_of(p(2)); Engine::run(2); is(scalar @{ $w{defeated} }, 1, 'Zentrum weg: ausgeschieden'); ok(!$w{over}, 'zwei spielen weiter');
    $_->{alive} = 0 for map { grep { $_->{bp} =~ /town/ } Engine::entities_of(p($_)) } 1, 3; Engine::run(3); is(scalar @{ $w{winner} || [] }, 1, 'genau ein Sieger bei gleichzeitigem Fall'); is($w{over}, 1, 'einmal Schluss');
},
surrender => sub {
    my $quit = sub { Lua::call($Lua::G{Core_SetPlayerDefeated}, $_[0], undef, Engine::c('WR_ELIMINATION')) };
    start(['english', 1], ['french', 1], ['hre', 1]); Engine::click(p(1), 'free'); Engine::run(2);
    $quit->(p(2)); Engine::run(2); ok(!$w{over}, 'einer gibt auf, zwei spielen weiter'); is(${ f(2, 'alive') }, 0, 'wer aufgibt, ist raus');
    $quit->(p(3)); Engine::run(2); is(scalar @{ $w{winner} || [] }, 1, 'ein Sieger nach Aufgabe'); is($w{winner}[0], p(1), 'der Letzte gewinnt'); is($w{over}, 1, 'Aufgabe beendet die Partie einmal');
    is(scalar @{ $w{defeated} }, 2, 'niemand scheidet doppelt aus'); is(eor('errors'), 0, 'Aufgabe ohne Fehler');
    start(['english', 1], ['french', 1]); $quit->(p(2)); Engine::run(2); is($w{winner}[0], p(1), 'Aufgabe schon im Startfenster');
},
unfinished_center => sub {
    start(['english', 1], ['french', 0]); Engine::click(p(1), 'free'); Engine::run(2);
    my $n = Engine::entity(p(1), 'building_town_center_eng', 0, 0, 0.5); $n->{t} = -1000; $_->{alive} = 0 for grep { $_ != $n } Engine::entities_of(p(1)); Engine::run(2); is($w{winner}[0], p(2), 'Baustelle rettet nicht');
    start(['english', 1], ['french', 0]); Engine::click(p(1), 'free'); Engine::run(2); $_->{ruin} = 1 for Engine::entities_of(p(2)); Engine::run(2); is($w{winner}[0], p(1), 'Ruine zählt nicht als Zentrum');
},
diplomacy => sub {
    start(['english', 1], ['french', 1], ['hre', 1]); Engine::click(p(1), 'free'); my $ally = sub { (p(1)->{rel}{2} || { n => '' })->{n} };
    Engine::click(p(1), 'pact2'); isnt_ally($ally, 'Angebot allein'); Engine::click(p(2), 'pact1'); is($ally->(), 'R_ALLY', 'Annahme');
    Engine::click(p(2), 'pact1'); Engine::run(25); is($ally->(), 'R_ALLY', 'Kündigungsfrist'); Engine::run(8); is($ally->(), 'R_ENEMY', 'Kündigung wirkt');
    Engine::click(p(1), 'pact3'); Engine::run(62); Engine::click(p(3), 'pact1'); is((p(1)->{rel}{3} || { n => '-' })->{n}, '-', 'Angebot verfallen');
    Engine::run(40); Engine::click(p(1), 'pact2'); Engine::click(p(2), 'pact1'); $_->{alive} = 0 for Engine::entities_of(p(3)); Engine::run(3); is($ally->(), 'R_ENEMY', 'die letzten zwei sind Gegner');
},
score => sub {
    start(['english', 1], ['french', 0]); Engine::click(p(1), 'free'); Engine::run(2); my $base = Engine::field($Lua::G{EOR}, 'x') // 0; my $pts = sub { Engine::P(Lua::call($Lua::G{EOR_Points}, Engine::seat(1))) };
    is($pts->(), 0, 'Startbestand zählt nicht'); p(1)->{res}{wood} += 40; Engine::run(1); is($pts->(), 4, 'vierzig Holz'); Engine::squad(p(1), 'unit_spearman_2_eng', 0, 0); Engine::run(1); is($pts->(), 9, 'Einheit');
    building(p(1), 'house_control'); Engine::run(1); is($pts->(), 19, 'Gebäude'); my $kill = sub { my ($bp, @more) = @_; Engine::fire('GE_EntityKilled', @more, victimOwner => p(2), victim => (bless { id => 9, bp => $bp, hp => 1 }, 'Entity'), killer => (Engine::squads_of(p(1)))[0]) }; $kill->('gaia_herdable_sheep'); is($pts->(), 19, 'Schaf zählt nicht'); $kill->('unit_trebuchet_4_cw_fre', numRemainingEntities => 2); is($pts->(), 19, 'Trupp steht noch'); $kill->('unit_spearman_1_fre', numRemainingEntities => 0); is($pts->(), 29, 'Einheit besiegt');
    my ($t) = Engine::entities_of(p(2)); Engine::fire('GE_EntityKilled', victimOwner => p(2), victim => $t, killerOwner => p(1)); is($pts->(), 49, 'Gebäude zerstört');
    Engine::fire('GE_EntityKilled', victimOwner => p(1), victim => $t, killerOwner => p(1)); is($pts->(), 49, 'eigenes zählt nicht');
},
rivals => sub {
    start(['english', 1], ['french', 0, 'GD_Easy']); Engine::click(p(1), 'free'); rich(p(2)); my $s = Engine::squad(p(2), 'unit_spearman_1_fre', 0, 0); Engine::run(5);
    ok($s->{locked}, 'vor dem ersten Angriff gebremst'); Engine::run(60); ok(abs($s->{x} - p(2)->{x}) < 60, 'kehrt heim'); is(f(2, 'age'), 1, 'kein früher Aufstieg');
    Engine::squad(p(2), 'unit_villager_1_fre', p(2)->{x}, 0) for 1 .. 12; my ($tc) = Engine::entities_of(p(2)); push @{ $tc->{q} }, { bp => 'unit_villager_1_fre', left => 99 }; Engine::run(2); is(scalar @{ $tc->{q} }, 0, 'Grenze der Arbeiter');
    $w{time} = 479; $_->{next} = 479 for @{ $w{rules} }; Engine::run(70); is(f(2, 'age'), 2, 'Aufstieg nach 8 Minuten'); $w{time} = 905; $_->{next} = 905 for @{ $w{rules} }; Engine::run(3); ok(p(2)->{unlocked}, 'nach 15 Minuten frei');
},
housing => sub {
    start(['english', 1], ['french', 0]); Engine::click(p(1), 'free'); Engine::squad(p(1), 'unit_villager_1_eng', 0, 0) for 1 .. 2; Engine::run(2); ok(shown('msg1') =~ /:\d+$/ && shown('msg1') ne shown('t_mod'), 'knapper Wohnraum gemeldet'); my $near = shown('msg1');
    Engine::squad(p(1), 'unit_villager_1_eng', 0, 0) for 1 .. 4; Engine::run(2); ok(shown('msg1') ne $near, 'voller Wohnraum gemeldet');
},
idle => sub {
    start(['english', 1], ['french', 0]); Engine::click(p(1), 'free'); Engine::run(55); is(${ shown('msg1_show') }, 0, 'noch still'); Engine::run(8); ok(${ shown('msg1_show') }, 'nach einer Minute gemeldet');
    Engine::click(p(1), 'msg1'); ok($w{camera}, 'Klick springt'); Engine::run(20); is(${ shown('msg1_show') }, 0, 'nicht sofort wieder');
},
rps => sub {
    start(['english', 1], ['french', 0]); Engine::click(p(1), 'rps'); is(p(1)->{avail}{unit_manatarms_3_eng}, 'ITEM_REMOVED', 'kein Waffenknecht'); is(p(1)->{avail}{unit_archer_3_eng} // '-', '-', 'Yeoman bleibt als Schütze'); is(p(2)->{avail}{unit_knight_3_fre}, 'ITEM_REMOVED', 'kein Chevalier');
},
flock => sub { start(['english', 1], ['french', 0]); Engine::click(p(1), 'free'); Engine::run(262); is(count(p(1), 'sheep'), 3, 'Nachwuchs'); },
auto_start => sub { start(['english', 1], ['french', 0]); Engine::run(62); is(eor('mode'), 'free', 'beginnt nach einer Minute von selbst') },
saved => sub { start(['english', 1], ['french', 0]); Engine::click(p(1), 'free'); $w{ui} = {}; Lua::call($Lua::G{EOR_OnGameRestore}); ok($w{ui}{xaml}, 'Oberfläche nach dem Laden');
    Engine::run(5); my $points = sub { my ($n) = Lua::call($Lua::G{EOR_Points}, Lua::get(Lua::get($Lua::G{EOR}, S('players')), 1)); $n }; my $before = $points->();
    my %have = %{ p(1)->{res} }; $_ = 0 for values %{ p(1)->{res} }; Lua::call($Lua::G{EOR_OnGameRestore}); Engine::run(1); $_ += 1000 for values %have; %{ p(1)->{res} } = %have; Engine::run(5); is($points->(), $before, 'Laden bringt keine Punkte');
    p(1)->{res}{wood} += 100; Engine::run(2); is($points->(), $before + 10, 'danach zählt Abgeliefertes wieder');
},
# Zu zweit muss jeder Klick über das Netz, gegen den Computer wirkt er direkt.
network => sub {
    start(["english", 1], ["french", 1]); $w{sent} = 0; Engine::click(p(1), "free"); is($w{sent}, 1, "Klick geht durchs Netz"); is(eor("mode"), "free", "und kommt an");
    start(["english", 1], ["french", 0]); $w{sent} = 0; Engine::click(p(1), "free"); is($w{sent}, 0, "allein ohne Netz"); is(eor("mode"), "free", "wirkt direkt");
    ok($w{ui}{xaml} =~ m{HorizontalAlignment="Left" VerticalAlignment="Top" Margin="16,90,0,0"(?!.*start_show)}s, "Leiste liegt zuoberst");
},
# AoE4 vergibt die Plätze zufällig: Hier hat der Computer Platz 1.
swapped => sub {
    start(["french", 0], ["english", 1]); $w{local} = p(2); Engine::run(1); ok(${ shown("host_show") }, "der Mensch wählt auch auf Platz 2");
    Engine::click(p(2), "mission3"); is(eor("mode"), "campaign", "Einsatz von Platz 2"); is(eor("errors"), 0, "ohne Fehler"); Engine::run(20); ok(!$w{over}, "läuft weiter");
    start(["french", 0], ["english", 1]); Engine::click(p(2), "free"); is(eor("mode"), "free", "freies Spiel von Platz 2");
},
campaign_off => sub {
    start(["english", 1], ["french", 0]); ok($w{ui}{xaml} !~ m{\[mission1\]|\[intro}, "keine Einsätze im Startfenster"); ok($w{ui}{xaml} =~ m{\[free\]}, "aber freies Spiel");
},
mission_seats => sub { start(['english', 1], ['french', 0], ['hre', 0]); Engine::click(p(1), 'mission1'); is(eor('mode'), 'wait', 'Kampagne nur zu zweit') },
interface => sub {
    start(['english', 1], ['french', 0], ['hre', 0]); Engine::click(p(1), 'free'); my $x = $w{ui}{xaml}; my $d = $w{ui}{data};
    # XAML muss wohlgeformt sein
    my @open; (my $y = $x) =~ s/"[^"]*"/""/g; while ($y =~ /<(\/?)([\w.]+)([^>]*?)(\/?)>/g) { if ($1) { my $o = pop @open; ok(($o // '') eq $2, "XAML schließt $2"); last if ($o // '') ne $2 } elsif (!$4) { push @open, $2 } } ok(!@open, 'XAML vollständig');
    my (%miss); while ($x =~ /\{Binding \[(\w+)\](?:\[(\w+)\])?/g) { my $v = Lua::get($d, S($1)); $v = Lua::get($v, S($2)) if $2 && $v; $miss{ $2 ? "$1.$2" : $1 } = 1 unless defined $v } is(join(',', sort keys %miss), '', 'jede Bindung hat einen Wert');
    ok(length($x) < 60000, 'Größe der Oberfläche');
    Engine::click(p(1), 'toggle'); is(${ shown('panel_show') }, 0, 'Leiste zu');
},
);
sub isnt_ally { my ($f, $n) = @_; ok($f->() ne 'R_ALLY', $n) }

# Einsätze: Aufstellung, Aufträge und Wachen
sub sheet { my ($s, $x, $z) = @_; $s->{x} = $x - 96; $s->{z} = 96 - $z; delete $s->{to} }
sub mission { my ($n, $a, $b, $level) = @_; start([$a, 1], [$b, 0, $level // 'GD_Normal']); Engine::click(p(1), "mission$n"); is(eor('mode'), 'campaign', "Einsatz $n läuft"); is(eor('errors'), 0, "Einsatz $n ohne Fehler"); $_->{prog} = 1 for @{ $w{entities} }; Engine::run(6) }
sub guards_off { $_->{alive} = 0 for grep { $_->{bp} !~ /villager/ } Engine::squads_of(p(2)) }
$tests{mission1} = sub { mission(1, 'english', 'english'); is(count(p(1), 'villager'), 6, '01 Leute'); is(count(p(1), 'spearman'), 4, '01 Speere'); is(p(1)->{res}{food}, 360, '01 Vorrat'); is(count(p(2), 'stable|cavalry_control'), 1, '01 Stall');
    my @v = grep { $_->{bp} =~ /villager/ } Engine::squads_of(p(1)); sheet($_, 96, 124) for @v[0 .. 2]; Engine::run(1.5); is(shown('goal1_count'), '3 / 3', '01 Linie'); ok(!$w{over}, '01 noch offen'); sheet($_, 94, 68) for @v[0 .. 2]; Engine::run(1.5); is($w{winner}[0], p(1), '01 gewonnen') };
$tests{mission2} = sub { mission(2, 'english', 'english'); rich(p(1)); my $h = sub { my $e = Engine::entity(p(1), 'building_house_control_eng', 0, 0); sheet($e, @_) }; $h->(48, 58); $h->(72, 74); Engine::run(1.5); is(shown('goal2_count'), '1 / 1', '02 Haus'); Engine::click(p(1), 'age'); Engine::run(63); is($w{winner}[0], p(1), '02 gewonnen') };
$tests{mission3} = sub { mission(3, 'english', 'french'); is(p(2)->{ai}, 1, '03 volle Partie'); $_->{alive} = 0 for Engine::entities_of(p(2)); Engine::run(2); is($w{winner}[0], p(1), '03 gewonnen') };
$tests{mission4} = sub { mission(4, 'french', 'french', 'GD_Hard'); is(count(p(2), 'gate'), 1, '04 Tor'); my @v = grep { $_->{bp} =~ /villager/ } Engine::squads_of(p(1)); my $g = (grep { $_->{bp} =~ /gate/ } Engine::entities_of(p(2)))[0]; sheet($v[0], 97, 87); Engine::run(1.5); sheet($v[0], 52, 50); Engine::run(1.5); is(shown('goal2_count'), '0 / 1', '04 besetzt zählt nicht'); guards_off(); Engine::run(1.5); is(shown('goal2_count'), '1 / 1', '04 frei zählt'); $g->{alive} = 0; Engine::run(1.5); is($w{winner}[0], p(1), '04 gewonnen') };
$tests{mission4_wave} = sub { mission(4, 'french', 'french', 'GD_Expert'); my $k = count(p(2), 'unit_(?!villager)'); Engine::run(60); ok(count(p(2), 'unit_(?!villager)') > $k, '04 Rekruten'); ok(p(2)->{res}{food} < 1500, '04 Rekruten kosten'); Engine::run(145); my @a = grep { ($_->{last} // '') eq 'attack' && $_->{to} } Engine::squads_of(p(2)); is(scalar @a, 6, "04 erste Welle: elf Rekruten, fünf bleiben"); is(Lua::call($Lua::G{EOR_WaveSize}, 4, 30), 20, "Obergrenze der Welle"); is(Lua::call($Lua::G{EOR_WaveSize}, 1, 30), 0, "Einsteiger schickt keine Welle") };
$tests{mission5} = sub { mission(5, 'french', 'hre'); is(count(p(2), 'house'), 6, '05 Wachdörfer'); $_->{alive} = 0 for grep { $_->{bp} =~ /house/ } Engine::entities_of(p(2)); Engine::run(1.5); is(shown('goal1_count') . ' ' . shown('goal2_count'), '3 / 3 3 / 3', '05 geräumt'); ok(!$w{over}, '05 Zentrum steht noch') };
$tests{mission6} = sub { mission(6, 'french', 'hre'); is(shown('goal1_count'), '1 / 1', '06 Nordplatz'); my $e = Engine::entity(p(1), 'building_town_center_fre', 0, 0, 0.2); $e->{t} = -5; sheet($e, 98, 105); Engine::run(3); ok((grep { ($_->{last} // '') eq 'attack' } Engine::squads_of(p(2))), '06 Wache greift die Baustelle an'); is(shown("goal2_count"), "0 / 1", "06 Baustelle zählt nicht"); Engine::run(15); is($w{winner}[0], p(1), '06 gewonnen') };

# "--teil 1/2" läuft neben "--teil 2/2", sonst Namen einzelner Prüfungen
my @names = sort keys %tests;
my $whole = !@ARGV;
if (($ARGV[0] // "") eq "--teil" && $ARGV[1] =~ /^(\d)\/(\d)$/) { my ($a, $b) = ($1, $2); my $i = 0; @names = grep { $i++ % $b == $a - 1 } @names; @ARGV = () }
@names = @ARGV if @ARGV;
for my $n (@names) { my $before = $fail; eval { $tests{$n}->(); 1 } or do { $fail++; print "ABBRUCH $n: $@" }; if ($fail > $before) { print "  in $n; Protokoll:\n", map { "    $_\n" } grep { /FEHLER|Keine|fehlt|statt/ } @Engine::log[ 0 .. ($#Engine::log > 12 ? 12 : $#Engine::log) ] } }

unless (@ARGV) {
    # Statisch: jeder globale Name stammt aus dem Mod, der Lua-Bibliothek oder der Doku
    my %lua = map { $_ => 1 } qw(print type tostring tonumber ipairs pairs pcall math table string _G import);
    # Nicht in der Konstantenliste der Doku, aber in ihren Funktionstexten oder in veröffentlichten Mods
    my %seen = map { $_ => 1 } qw(RT_Food RT_Wood RT_Gold RT_Stone ITEM_REMOVED ITEM_LOCKED ITEM_UNLOCKED ITEM_DEFAULT R_ALLY R_ENEMY WR_ELIMINATION GD_Easy GD_Normal GD_Hard GD_Expert);
    for my $n (sort keys %Lua::READ) { next unless %{ $Lua::READ{$n} }; next if $Lua::WRITTEN{$n} || $lua{$n} || $seen{$n} || $Engine::extra{$n} || $Engine::api->{$n} || $Engine::const->{$n}; $fail++; print "FEHLER  unbekannter Name $n in ", join(', ', sort keys %{ $Lua::READ{$n} }), "\n" }
    # Jeder Textschlüssel im Quelltext braucht einen Eintrag, zusammengesetzte prüft das Protokoll
    $fail++, print "FEHLER  Text fehlt: $_\n" for keys %Engine::missing;
    my @unused = grep { $Engine::api->{$_} && !$Engine::called{$_} } keys %Lua::READ; print "Nie aufgerufen: @unused\n" if @unused && $whole;
    printf "%d Funktionen aus der Doku aufgerufen\n", scalar keys %Engine::called;
}
print "$pass Prüfungen bestanden, $fail Fehler\n";
exit($fail ? 1 : 0);
