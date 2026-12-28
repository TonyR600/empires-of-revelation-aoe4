# Attrappe der Spielumgebung. Prüft jeden Aufruf gegen Parameterzahl und Typen
# der offiziellen Doku und hält gerade so viel Zustand, dass Regeln ablaufen.
# Sie zeigt, dass unsere Logik stimmt. Ob AoE4 sich genauso verhält, zeigt nur
# das Spiel.
package Engine;
use strict;
use warnings;
use FindBin;
require "$FindBin::Bin/../tools/lua.pl";
require "$FindBin::Bin/../tools/apidoc.pl";
our ($api, $const) = ApiDoc::load_();
die "Offizielle Doku nicht gefunden. Pfad in EOR_SCARDOCS angeben.\n" unless $api;
our (%w, %called, @log);
sub S { Lua::S($_[0]) } sub P { Lua::P($_[0]) } sub B { Lua::B($_[0]) }
sub pos_ { my $t = Lua::table(); my @n = qw(x y z); Lua::set($t, S($n[$_]), $_[$_]) for 0 .. 2; $t }
sub xz { (Lua::get($_[0], S('x')), Lua::get($_[0], S('z'))) }
sub cost_t { my $t = Lua::table(); Lua::set($t, S($_), $_[0]{$_}) for keys %{ $_[0] }; $t }
sub group { bless { m => [], n => $_[1] }, $_[0] }
sub alive { grep { $_->{alive} } @{ $_[0]{m} } }

# Grundwerte der Attrappe, absichtlich andere als unsere
sub base_cost { my $n = shift; $w{cost}{$n} //= { food => 60 + length($n), wood => 33, gold => 7, stone => 0 } }
sub price { my ($p, $n) = @_; my %c = %{ base_cost($n) }; $c{$_} += $p->{mod}{"$n|$_"} // 0 for keys %c; \%c }

our %KIND = (PlayerID => 'Player', 'Player&' => 'Player', EGroupID => 'EGroup', SGroupID => 'SGroup', EntityID => 'Entity', SquadID => 'Squad',
    ScarEntityPBG => 'BP', ScarSquadPBG => 'BP', ScarUpgradePBG => 'BP', PropertyBagGroup => 'BP');
sub check {
    my ($name, @a) = @_;
    my @p = @{ $api->{$name} };
    @p = () if @p == 1 && $p[0] eq '';
    push @p, ('Variable OPT_v') x 8 if @p && $p[-1] =~ /^argc/;   # "up to 9 additional values"
    @a <= @p or Lua::fail("$name: " . @a . ' Werte, die Doku kennt ' . @p);
    for my $i (0 .. $#p) {
        my ($ty, $pn) = $p[$i] =~ /^(.*?)\s*(\w+)$/; $ty =~ s/&amp;/&/g;
        my $opt = $p[$i] =~ /OPT_/; my $v = $a[$i]; my $lt = Lua::type($v);
        if ($lt eq 'nil') {
            next if $opt || $i > $#a && $name =~ /^(Camera_MoveTo)$/;   # Doku nennt keine Pflichtwerte, Mods lassen sie weg
            next if $name =~ /^Core_SetPlayer/ && $pn eq 'presentationFunction';   # Mod ohne eigenes Schlussbild
            next if $name eq 'Util_ScarPos' && $pn eq 'ypos';   # Doku: ohne Höhe gilt der Boden
            next if $name eq 'UI_CreateDataContext' || $name eq 'UI_CreateCommand';
            Lua::fail("$name: Parameter '$pn' ($ty) fehlt");
        }
        # Beschreibungstext der Doku erlaubt mehr als die Typangabe ("a given position", "any of: entity, squad, ...")
        next if $name eq 'Cmd_Move' && $pn eq 'position' && $lt eq 'table' || $name eq 'Util_GetPlayerOwner' && $v;
        next if $name =~ /^Loc_/ && $i == 0 && $name ne 'Loc_FormatInteger';   # Mods übergeben "\$Kennung:Nummer" als Text
        my $k = $KIND{$ty};
        my $ok = $k ? ref $v eq $k : $ty eq 'String' ? $lt eq 'string' : $ty eq 'Real' ? $lt eq 'number' : $ty eq 'Boolean' ? $lt eq 'boolean'
            : $ty eq 'Position' ? $lt eq 'table' : $ty eq 'Integer' ? ($lt eq 'number' || ref $v eq 'Const' || ref $v eq 'BP') : 1;
        $ok or Lua::fail("$name: Parameter '$pn' soll $ty sein, ist " . (ref $v || $lt));
    }
}
# Nicht in der Doku, aber der übliche Weg veröffentlichter Mods (AOE4-AdvancedGameSettings, aoe4-archon)
our %extra = map { $_ => 1 } qw(Network_RegisterEvent Network_CallEvent);
sub def { my ($n, $f) = @_; $Lua::G{$n} = sub { $called{$n}++; $extra{$n} ? () : $api->{$n} ? check($n, @_) : Lua::fail("$n steht nicht in der Doku"); $f->(@_) } }
sub c { my $n = shift; $w{const}{$n} //= bless { n => $n }, 'Const' }
sub res { my $r = $_[0]{n}; $r =~ s/^RT_//; lc $r }
our $id = 100;
sub entity { my ($p, $bp, $x, $z, $prog) = @_; my $e = bless { id => ++$id, bp => $bp, p => $p, x => $x, z => $z, prog => $prog // 1, alive => 1, hp => 1000 + length $bp, q => [], t => 0 }, 'Entity'; push @{ $w{entities} }, $e; $e }
sub squad { my ($p, $bp, $x, $z) = @_; my $s = bless { id => ++$id, bp => $bp, p => $p, x => $x, z => $z, alive => 1, hp => 50 + length $bp, idle => 1 }, 'Squad'; push @{ $w{squads} }, $s; $s }
sub etype {
    my ($bp, $t) = @_;
    return $bp =~ /town_center/ if $t eq 'town_center'; return $bp =~ /unit_villager/ if $t eq 'villager'; return $bp =~ /unit_scout/ if $t eq 'scout'; 0;
}
sub fire { my ($e, %f) = @_; my $c = Lua::table(); Lua::set($c, S($_), $f{$_}) for keys %f; Lua::call($_, $c) for @{ $w{events}{$e} || [] } }

sub reset_ {
    my (@seats) = @_;   # [Volk, Mensch?, Stufe]
    %w = (time => 0, entities => [], squads => [], players => [], rules => [], events => {}, const => {}, egroups => {}, sgroups => {}, cost => {}, ui => {}, over => 0, freequeue => 0);
    our %missing;
    @log = (); Lua::setup();
    $Lua::G{print} = sub { push @log, P(Lua::call($Lua::G{tostring}, $_[0])); $missing{$1} = 1 if $log[-1] =~ /Text fehlt: (\S+)/; return };
    my $n = 0;
    for my $s (@seats) {
        my $a = 6.283 * $n / @seats;
        my $p = bless { id => ++$n, race => $s->[0], human => $s->[1], level => $s->[2] // 'GD_Normal', res => { food => 200, wood => 150, gold => 100, stone => 0 }, up => {}, mod => {}, rel => {}, avail => {}, x => 120 * cos $a, z => 120 * sin $a, ai => 1, name => "Reich $n" }, 'Player';
        push @{ $w{players} }, $p;
        my %c = (english => 'eng', french => 'fre', hre => 'hre', byzantine => 'byz'); my $c = $c{ $s->[0] } // 'chi';
        entity($p, "building_town_center_capital_$c", $p->{x}, $p->{z});
        squad($p, "unit_villager_1_$c", $p->{x} + $_, $p->{z} + 8) for 1 .. 7;
        squad($p, "unit_scout_1_$c", $p->{x}, $p->{z} - 8);
        $p->{civ} = $c;
    }
    define();
    $w{local} = $w{players}[0];
}
sub load_mod {
    my $scar = "$FindBin::Bin/../assets/scar";
    my %done;
    # Skripte des Spiels, die auch die Vorlage des Editors einbindet
    my @base = qw(cardinal.scar winconditions/annihilation.scar winconditions/elimination.scar winconditions/surrender.scar gameplay/event_cues.scar gameplay/currentageui.scar);
    $Lua::G{import} = sub {
        my $f = P($_[0]); return if $done{$f}++;
        Lua::fail("surrender.scar braucht annihilation.scar") if $f eq "winconditions/surrender.scar" && !$done{"winconditions/annihilation.scar"};
        return if grep { $f eq $_ } @base;
        open my $h, '<', "$scar/$f" or Lua::fail("import: $f fehlt"); local $/; my $src = <$h>;
        Lua::load_($src, $f)->(); return;
    };
    open my $h, '<', "$scar/winconditions/eor.scar" or die; local $/; my $src = <$h>;
    Lua::load_($src, 'eor.scar')->();
    Lua::call($Lua::G{EOR_OnGameSetup}); Lua::call($Lua::G{EOR_OnInit});
}
# Zeit in Schritten von 0,125 s wie der Spieltakt
sub run {
    my $end = $w{time} + $_[0];
    while ($w{time} < $end) {
        $w{time} += 0.125;
        for my $e (grep { $_->{alive} } @{ $w{entities} }) {
            $e->{prog} = 1 if $e->{prog} < 1 && ($e->{t} += 0.125) > 10;
            my $q = $e->{q}[0] or next;
            if (($q->{left} -= 0.125) <= 0 && pop_($e->{p}) < cap($e->{p})) { shift @{ $e->{q} }; squad($e->{p}, $q->{bp}, $e->{x} + 5, $e->{z} + 5) }
        }
        for my $s (grep { $_->{alive} && $_->{to} } @{ $w{squads} }) {
            my ($dx, $dz) = ($s->{to}[0] - $s->{x}, $s->{to}[1] - $s->{z}); my $d = sqrt($dx * $dx + $dz * $dz);
            if ($d < 0.5) { delete $s->{to}; $s->{idle} = 1 } else { my $k = 0.5 / $d; $k = 1 if $k > 1; $s->{x} += $dx * $k; $s->{z} += $dz * $k }
        }
        for my $r (@{ $w{rules} }) {
            next if $r->{dead} || $w{time} < $r->{next};
            $w{current} = $r; Lua::call($r->{f}); if ($r->{every}) { $r->{next} += $r->{every} } else { $r->{dead} = 1 }
        }
        @{ $w{rules} } = grep { !$_->{dead} } @{ $w{rules} };
    }
}
sub squads_of { my $p = shift; grep { $_->{alive} && $_->{p} == $p } @{ $w{squads} } }
sub entities_of { my $p = shift; grep { $_->{alive} && $_->{p} == $p } @{ $w{entities} } }
sub pop_ { scalar grep { $_->{bp} =~ /^unit/ } squads_of($_[0]) }
sub cap { my $c = 0; $c += $_->{prog} < 1 ? 0 : $_->{bp} =~ /town_center|house/ ? 10 : 0 for entities_of($_[0]); $c > 200 ? 200 : $c }
sub click { my ($p, $n, $shift) = @_; local $w{local} = $p; local $w{shift} = $shift; Lua::call($Lua::G{"EOR_Click_$n"} // die "Knopf $n fehlt") }
sub seat { Lua::get(Lua::get($Lua::G{EOR}, S('players')), $_[0]) }
sub field { my $v = shift; $v = Lua::get($v, /^\d+$/ ? $_ : S($_)) for @_; P($v) }

sub define {
    $Lua::G{$_} = c($_) for qw(RT_Food RT_Wood RT_Gold RT_Stone CT_Personnel MUT_Addition MUT_Multiplication MAT_EntityType ITEM_REMOVED ITEM_LOCKED ITEM_UNLOCKED ITEM_DEFAULT
        PITEM_Spawn PITEM_Upgrade R_ALLY R_ENEMY WR_ELIMINATION GD_Easy GD_Normal GD_Hard GD_Expert SCMD_Gather SCMD_Stop GE_EntityKilled GE_SquadKilled);
    my $one = sub { my ($k, $f) = @_; def($k, $f) };
    my %d = (
        Core_RegisterModule => sub { $w{module} = P($_[0]); return },
        Core_SetPlayerDefeated => sub { push @{ $w{defeated} }, $_[0]; $_->{alive} = 0 for entities_of($_[0]), squads_of($_[0]); my $t = Lua::table(); Lua::set($t, S("id"), $_[0]); Lua::call($Lua::G{EOR_OnPlayerDefeated}, $t, $_[2]); return },
        Core_SetPlayerVictorious => sub { push @{ $w{winner} }, $_[0]; return },
        Core_OnGameOver => sub { $w{over}++; Lua::call($Lua::G{EOR_OnGameOver}); return },
        Core_SetMutualPlayerRelationship => sub { $_[0]{rel}{ $_[1]{id} } = $_[1]{rel}{ $_[0]{id} } = $_[2]; return },
        Player_ObserveRelationship => sub { $_[0]{rel}{ $_[1]{id} } // c('R_ENEMY') },
        World_GetPlayerCount => sub { scalar @{ $w{players} } }, World_GetPlayerAt => sub { $w{players}[ $_[0] - 1 ] },
        World_GetGameTime => sub { $w{time} }, World_PosInBounds => sub { my ($x, $z) = xz($_[0]); B(abs $x < 200 && abs $z < 200) },
        Game_GetLocalPlayer => sub { $w{local} }, UI_IsReplay => sub { B(0) }, UI_IsQueueModifierDown => sub { B($w{shift}) },
        # Wie in AoE4: nur angemeldete Namen kommen an, gerufen als Name(Spieler, Text).
        Network_RegisterEvent => sub { $w{network}{ P($_[0]) } = 1; return },
        Network_CallEvent => sub { my $n = P($_[0]); Lua::fail("Ereignis $n ist nicht angemeldet") if !$w{network}{$n}; return if 2 > grep { $_->{human} } @{ $w{players} }; $w{sent}++; Lua::call($Lua::G{$n} // Lua::fail("Funktion $n fehlt"), $w{local}, $_[1]); return },
        World_IsMultiplayerGame => sub { B((grep { $_->{human} } @{ $w{players} }) > 1) },
        Core_GetPlayersTableEntry => sub { my $t = Lua::table(); Lua::set($t, S("id"), $_[0]); $t },
        Player_GetRaceName => sub { S($_[0]{race}) }, Player_GetDisplayName => sub { S($_[0]{name}) },
        Player_GetUIColour => sub { my $t = Lua::table(); Lua::set($t, S($_), 100) for qw(r g b a); $t },
        AI_IsAIPlayer => sub { B(!$_[0]{human}) }, AI_GetDifficulty => sub { c($_[0]{level}) }, AI_Enable => sub { $_[0]{ai} = Lua::t($_[1]) ? 1 : 0; return },
        AI_UnlockAll => sub { $_[0]{unlocked}++; return }, AI_LockSquads => sub { $_->{locked} = 1 for alive($_[1]); return },
        Rule_AddGlobalEvent => sub { push @{ $w{events}{ $_[1]{n} } }, $_[0]; return }, Rule_RemoveGlobalEvent => sub { my $f = $_[0]; $_ = [ grep { $_ != $f } @$_ ] for values %{ $w{events} }; return },
        Rule_AddOneShot => sub { push @{ $w{rules} }, { f => $_[0], next => $w{time} + ($_[1] // 0) }; 1 },
        Rule_AddInterval => sub { push @{ $w{rules} }, { f => $_[0], next => $w{time} + $_[1], every => $_[1] }; 1 },
        Rule_Remove => sub { my $f = $_[0]; $_->{f} == $f and $_->{dead} = 1 for @{ $w{rules} }; return }, Rule_RemoveMe => sub { $w{current}{dead} = 1; return },
        Loc_GetString => sub { my $k = P($_[0]); $k =~ /^\$[0-9a-f]{32}:\d+$/ or Lua::fail("Text: $k"); S($k) },
        Loc_FormatText => sub { my $k = P(shift); $w{fmt}{$k} = grep { defined } @_; S(join ' ', $k, map { P($_) } grep { defined } @_) },
        Loc_FormatInteger => sub { S($_[0]) },
        Player_GetResource => sub { $_[0]{res}{ res($_[1]) } }, Player_SetResource => sub { $_[0]{res}{ res($_[1]) } = $_[2]; return },
        Player_GetCurrentPopulation => sub { pop_($_[0]) }, Player_GetCurrentPopulationCap => sub { cap($_[0]) }, Player_GetMaxPopulationCap => sub { 200 },
        Player_GetStartingPosition => sub { pos_($_[0]{x}, 0, $_[0]{z}) },
        Player_GetEntities => sub { my $g = group('EGroup'); $g->{m} = [ entities_of($_[0]) ]; $g }, Player_GetSquads => sub { my $g = group('SGroup'); $g->{m} = [ squads_of($_[0]) ]; $g },
        Player_GetNumGatheringSquads => sub { my $r = res($_[1]); scalar grep { ($_->{work} // '') eq $r } squads_of($_[0]) },
        Player_HasUpgrade => sub { B($_[0]{up}{ $_[1]{n} }) }, Player_CompleteUpgrade => sub { $_[0]{up}{ $_[1]{n} } = 1; return },
        Player_GetSquadBPCost => sub { cost_t(price($_[0], $_[1]{n})) }, Player_GetEntityBPCost => sub { cost_t(price($_[0], $_[1]{n})) },
        Player_GetUpgradeBPCost => sub { cost_t(price($_[0], $_[1]{n})) }, Player_GetUpgradeTimeCost => sub { 60 },
        (map { my $f = $_; $f => sub { $_[0]{avail}{ $_[1]{n} } = $_[2]{n}; return } } qw(Player_SetSquadProductionAvailability Player_SetEntityProductionAvailability)),
        Modify_EntityCost => sub { my ($p, $bp, $r, $v, $m) = @_; $m->{n} eq 'MUT_Addition' or Lua::fail('Rechenart'); $p->{mod}{ P($bp) . '|' . res($r) } += $v; return },
        Modify_UpgradeCost => sub { my ($p, $bp, $r, $v) = @_; $p->{mod}{ $bp->{n} . '|' . res($r) } += $v; return },
        Modify_EntityBuildTime => sub { $_[0]{speed}{ P($_[1]) } = $_[2]; return }, Modify_UpgradeBuildTime => sub { return },
        Modify_SquadMaxHealth => sub { $_->{hp} *= $_[1] for alive($_[0]); return }, Modify_EntityMaxHealth => sub { $_->{hp} *= $_[1] for alive($_[0]); return },
        Modifier_Create => sub { bless { n => P($_[1]), v => $_[4], bp => $_[5] }, 'Modifier' }, Modifier_ApplyToPlayer => sub { $_[1]{gather}{ $_[0]{n} } = $_[0]{v}; return },
        (map { my $f = $_; $f => sub { my $n = P($_[0]); $n =~ /^\w+$/ or Lua::fail("Bauplan $n"); $w{bp}{$n} //= bless { n => $n }, 'BP' } } qw(BP_GetSquadBlueprint BP_GetEntityBlueprint BP_GetUpgradeBlueprint)),
        BP_GetName => sub { S($_[0]{n}) }, BP_GetEntityBPBuildTime => sub { 30 },
        UI_OverrideUIProperty => sub { $w{module} and Lua::fail('zu spät'); $w{names}{ $_[0]{n} } = P($_[2]); return },
        FOW_RevealAll => sub { $w{open} = 1; return },
        Entity_GetBuildingProgress => sub { $_[0]{prog} }, Entity_IsUnderConstruction => sub { B($_[0]{prog} < 1) }, Entity_GetID => sub { $_[0]{id} }, Entity_GetBlueprint => sub { $w{bp}{ $_[0]{bp} } //= bless { n => $_[0]{bp} }, 'BP' },
        Entity_IsOfType => sub { live($_[0]); B(etype($_[0]{bp}, P($_[1]))) }, Entity_IsValid => sub { my $i = $_[0]; B(scalar grep { $_->{id} == $i && $_->{alive} } @{ $w{entities} }) },
        Entity_IsBuilding => sub { B($_[0]{bp} =~ /^building/) }, Entity_GetHealthMax => sub { $_[0]{hp} }, Entity_GetPosition => sub { live($_[0]); pos_($_[0]{x}, 0, $_[0]{z}) },
        Entity_HasProductionQueue => sub { live($_[0]); B($_[0]{bp} =~ /town_center|building_unit/) }, Entity_GetProductionQueueSize => sub { live($_[0]); scalar @{ $_[0]{q} } },
        Entity_GetProductionQueueItemType => sub { c('PITEM_Spawn') }, Entity_GetProductionQueueItem => sub { my $n = $_[0]{q}[ $_[1] ]{bp}; $w{bp}{$n} //= bless { n => $n }, 'BP' },
        Entity_CancelProductionQueueItem => sub { splice @{ $_[0]{q} }, $_[1], 1; $w{cancelled}++; return },
        Entity_QueueProductionItemByPBG => sub { my ($e, $t, $b) = @_; live($e); my $p = $e->{p}; if (!$w{freequeue}) { my $c = price($p, $b->{n}); $p->{res}{$_} -= $c->{$_} for keys %$c } push @{ $e->{q} }, { bp => $b->{n}, left => 15 }; B(1) },
        Entity_CreateFacing => sub { my ($x, $z) = xz($_[2]); my $e = entity($_[1], $_[0]{n}, $x, $z, 0); $e }, Entity_Spawn => sub { return }, Entity_ForceConstruct => sub { $_[0]{prog} = 1; return }, Entity_SnapToGridAndGround => sub { return },
        Entity_Destroy => sub { $_[0]{alive} = 0; return }, Entity_IsAlive => sub { B(!$_[0]{ruin}) },
        Squad_GetID => sub { $_[0]{id} }, Squad_GetBlueprint => sub { $w{bp}{ $_[0]{bp} } //= bless { n => $_[0]{bp} }, 'BP' }, Squad_IsOfType => sub { live($_[0]); B(etype($_[0]{bp}, P($_[1]))) },
        Squad_IsValid => sub { my $i = $_[0]; B(scalar grep { $_->{id} == $i && $_->{alive} } @{ $w{squads} }) }, Squad_GetHealthMax => sub { $_[0]{hp} }, Squad_GetPosition => sub { live($_[0]); pos_($_[0]{x}, 0, $_[0]{z}) },
        Squad_IsIdle => sub { B($_[0]{idle}) }, Squad_IsGatheringResourceType => sub { B(($_[0]{work} // '') eq res($_[1])) }, Squad_Destroy => sub { $_[0]{alive} = 0; return },
        (map { my ($k, $f) = @$_; $f . 'Group_CreateIfNotFound' => sub { $w{groups}{ $k . P($_[0]) } //= group($k, P($_[0])) }, $f . 'Group_Clear' => sub { $_[0]{m} = []; return },
            $f . 'Group_Add' => sub { live($_[1]); Lua::fail('Trupp in einer Gebäudegruppe') if $_[1]{herd}; push @{ $_[0]{m} }, $_[1]; return }, $f . 'Group_CountSpawned' => sub { scalar alive($_[0]) },
            $f . 'Group_ForEach' => sub { my ($g, $f) = @_; my $i = 0; for my $x (alive($g)) { last if Lua::t(Lua::f1(Lua::call($f, $g, ++$i, $x))) } return } } [ 'EGroup', 'E' ], [ 'SGroup', 'S' ]),
        SGroup_CreateUnique => sub { group('SGroup', ++$id) }, EGroup_GetSpawnedEntityAt => sub { (alive($_[0]))[ $_[1] - 1 ] },
        UnitEntry_DeploySquads => sub { my ($p, $g, $u, $at) = @_; my ($x, $z) = xz($at); for my $i (1 .. Lua::len($u)) { my $e = Lua::get($u, $i); my $b = Lua::get($e, S('sbp')); ref $b eq 'BP' or Lua::fail('sbp'); push @{ $g->{m} }, squad($p, $b->{n}, $x + $_, $z) for 1 .. Lua::get($e, S('numSquads')) } return },
        Cmd_Move => sub { my @t = xz($_[1]); $_->{to} = [@t], $_->{idle} = 0, $_->{last} = 'move' for alive($_[0]); return }, Cmd_AttackMove => sub { my @t = xz($_[1]); $_->{to} = [@t], $_->{idle} = 0, $_->{last} = 'attack' for alive($_[0]); return },
        LocalCommand_SquadEntity => sub { $_[0] == $w{local} or Lua::fail('nur für den eigenen Spieler'); my $e = (alive($_[3]))[0]; $_->{work} = $e->{res}, $_->{idle} = 0 for alive($_[1]); return },
        LocalCommand_Squad => sub { $_[0] == $w{local} or Lua::fail('nur für den eigenen Spieler'); $_->{work} = '', $_->{idle} = 1 for alive($_[1]); return },
        Misc_FindDepositsOfTypeCloseToPosition => sub { my $g = $w{deposits} //= group('EGroup'); my $r = res($_[0]); my ($x, $z) = xz($_[2]); push @{ $g->{m} }, map { bless { id => 1, alive => 1, res => $r, x => $x + 4 - $_, z => $z, herd => $r eq 'food' && $_ == 3 }, 'Entity' } 1 .. ($w{barren} ? 0 : 3); push @{ $g->{m} }, bless { id => 1, alive => 1, res => 'icon', x => $x, z => $z }, 'Entity'; $g },
        Entity_GetRemainingResourceDepositAmount => sub { $_[0]{res} eq 'icon' ? 0 : 150 },
        Entity_IsPartOfSquad => sub { B($_[0]{herd}) },
        Misc_GetSelectedEntities => sub { $_[0]{m} = [ @{ $w{selected} || [] } ]; return }, Misc_GetSelectedSquads => sub { $_[0]{m} = [ @{ $w{chosen} || [] } ]; return },
        Util_ScarPos => sub { pos_($_[0], 0, $_[1]) }, Util_GetPosition => sub { my ($s) = alive($_[0]); pos_($s->{x}, 0, $s->{z}) }, Util_GetPlayerOwner => sub { $_[0]{p} },
        Camera_MoveTo => sub { $w{camera} = $_[0]; return },
        UI_CreateCommand => sub { bless { n => P($_[0]) }, 'UICommand' }, UI_CreateDataContext => sub { bless { t => $_[0] }, "UIContext" },
        UI_AddChild => sub { my $t = $_[3]; $w{ui} = { xaml => ($w{ui}{xaml} // "") . P(Lua::get($t, S("Xaml"))), data => Lua::get($t, S("DataContext"))->{t} }; return },
        UI_SetDataContext => sub { Lua::fail("UI_SetDataContext will die rohe Tabelle") if ref $_[1] eq "UIContext"; $w{ui}{data} = $_[1]; return },
    );
    # Laut Doku ohne Parameter, in veröffentlichten Mods mit einem Wert benutzt.
    $api->{$_} = ['StackVar v'] for qw(UI_CreateCommand UI_CreateDataContext);
    def($_, $d{$_}) for sort keys %d;
}
sub live { my $o = $_[0]; ref $o && $o->{alive} or Lua::fail('Zugriff auf ein totes Objekt') }
1;
