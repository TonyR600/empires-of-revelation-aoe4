# Kleiner Übersetzer von Lua nach Perl, nur zum Prüfen der Skripte ohne Spiel.
# Deckt den Teil von Lua ab, den der Mod benutzt. Texte tragen intern ein
# führendes \x01, damit sie sich von Zahlen unterscheiden.
package Lua;
use strict;
use warnings;
no warnings 'recursion';
our (%G, %READ, %WRITTEN);
our $T = bless \(my $t = 1), 'LuaBool';
our $F = bless \(my $f = 0), 'LuaBool';
sub S  { "\x01$_[0]" }                       # Perl-Text -> Lua-Text
sub P  { my $v = $_[0]; defined $v && !ref $v && $v =~ s/^\x01//; $v }
sub B  { $_[0] ? $T : $F }
sub f1 { $_[0] }
sub t  { defined $_[0] && !(ref $_[0] && $_[0] == $F) }
sub type {
    my $v = $_[0];
    return 'nil' unless defined $v;
    return ref $v eq 'LuaBool' ? 'boolean' : ref $v eq 'CODE' ? 'function' : ref $v eq 'LuaTable' ? 'table' : 'userdata' if ref $v;
    return substr($v, 0, 1) eq "\x01" ? 'string' : 'number';
}
sub fail { my $m = shift; my $i = 0; while (my @c = caller($i++)) { die "$c[1]:$c[2]: $m\n" if $c[1] =~ /\.scar$|\.lua$/ } die "$m\n" }
sub table { my $t = bless { h => {}, k => {} }, 'LuaTable'; $t }
sub key { my $k = $_[0]; ref $k ? 'r' . (0 + $k) : $k =~ /^\x01/ ? $k : 0 + $k }
sub get {
    my ($t, $k) = @_;
    ref $t eq 'LuaTable' or fail('Zugriff auf ' . type($t) . ' mit Feld ' . (defined $k ? P($k) : 'nil'));
    return undef unless defined $k;
    $t->{h}{ key($k) };
}
sub set {
    my ($t, $k, $v) = @_;
    ref $t eq 'LuaTable' or fail('Schreiben in ' . type($t));
    defined $k or fail('Schlüssel ist nil');
    my $n = key($k);
    if (defined $v) { $t->{h}{$n} = $v; $t->{k}{$n} = $k } else { delete $t->{h}{$n}; delete $t->{k}{$n} }
}
sub len {
    my $v = $_[0];
    if (type($v) eq 'string') { return length P($v) }
    ref $v eq 'LuaTable' or fail('# auf ' . type($v));
    my $n = 0; $n++ while exists $v->{h}{ $n + 1 }; $n;
}
sub list { my $t = table(); my $n = 0; for (@_) { $n++; set($t, $n, $_) if defined } $t }
sub call { my $f = shift; ref $f eq 'CODE' or fail('Aufruf von ' . type($f)); $f->(@_) }
sub num { my $v = $_[0]; type($v) eq 'number' or fail('Rechnen mit ' . type($v)); $v }
sub cat { join '', map { my $y = type($_); $y eq 'string' || $y eq 'number' or fail("Verketten mit $y"); P($_) } @_ }
sub eq_ { my ($a, $b) = @_; return B(!defined $a && !defined $b) if !defined $a || !defined $b; return B(ref $a && ref $b && $a == $b) if ref $a || ref $b; my ($x, $y) = (type($a), type($b)); return $F if $x ne $y; B($x eq 'number' ? $a == $b : $a eq $b) }
sub lt { my ($a, $b) = @_; my ($x, $y) = (type($a), type($b)); $x eq $y && $x =~ /number|string/ or fail("Vergleich von $x mit $y"); B($x eq 'number' ? $a < $b : $a lt $b) }
sub le { my ($a, $b) = @_; my ($x, $y) = (type($a), type($b)); $x eq $y && $x =~ /number|string/ or fail("Vergleich von $x mit $y"); B($x eq 'number' ? $a <= $b : $a le $b) }
sub modulo { my ($a, $b) = (num($_[0]), num($_[1])); my $r = $a - $b * POSIX::floor($a / $b); $r }

# ------------------------------------------------------------------ Zerlegen
sub lex {
    my ($src, $file) = @_;
    my ($line, @t) = (1);
    for ($src) {
        while (1) {
            if (/\G([ \t\r]+)/gc) { next }
            if (/\G\n/gc) { $line++; next }
            if (/\G--\[\[(.*?)\]\]/gcs) { $line += ($1 =~ tr/\n//); next }
            if (/\G--[^\n]*/gc) { next }
            last if /\G\z/gc;
            if (/\G([A-Za-z_]\w*)/gc) {
                my $w = $1;
                push @t, [$w =~ /^(?:and|break|do|else|elseif|end|false|for|function|if|in|local|nil|not|or|repeat|return|then|true|until|while)$/ ? $w : 'name', $w, $line]; next;
            }
            if (/\G(0x[0-9a-fA-F]+|\d+\.?\d*(?:[eE][+-]?\d+)?|\.\d+)/gc) { my $n = $1; push @t, ['number', $n =~ /^0x/ ? hex $n : 0 + $n, $line]; next }
            if (/\G"((?:[^"\\\n]|\\.)*)"/gc || /\G'((?:[^'\\\n]|\\.)*)'/gc) {
                my $s = $1; my %e = (n => "\n", t => "\t"); $s =~ s/\\(.)/exists $e{$1} ? $e{$1} : $1/ge; push @t, ['string', $s, $line]; next;
            }
            if (/\G(\.\.\.|\.\.|==|~=|<=|>=|[-+*\/%^#<>=(){}\[\];:,.])/gc) { push @t, [$1, $1, $line]; next }
            /\G(.{0,20})/gcs; die "$file:$line: unbekanntes Zeichen bei '$1'\n";
        }
    }
    push @t, ['eof', '', $line];
    \@t;
}

# --------------------------------------------------------------- Übersetzen
our (@tok, $pos, $file, @scope, $uid);
$uid = 0;
sub peek { $tok[$pos][0] }
sub line { $tok[$pos][2] }
sub bad { die "$file:" . line() . ": $_[0], gefunden '$tok[$pos][1]'\n" }
sub take { my $w = shift; peek() eq $w or bad("erwartet '$w'"); $tok[ $pos++ ][1] }
sub try_ { peek() eq $_[0] ? do { $pos++; 1 } : 0 }
sub declare { my $n = shift; my $v = '$v' . ++$uid . "_$n"; $scope[-1]{$n} = $v; $v }
sub find { my $n = shift; for (reverse @scope) { return $_->{$n} if exists $_->{$n} } undef }
sub q_ { my $s = shift; $s =~ s/([\\'])/\\$1/g; "'$s'" }
sub str { 'Lua::S(' . q_($_[0]) . ')' }
sub at_ { "\n#line " . line() . " \"$file\"\n" }

sub block {
    push @scope, {};
    my $o = '';
    until (peek() =~ /^(?:eof|end|else|elseif|until)$/) {
        if (peek() eq 'return') {
            $o .= at_(); $pos++;
            my @e = peek() =~ /^(?:eof|end|else|elseif|until|;)$/ ? () : exprs();
            try_(';'); $o .= 'return (' . args(@e) . ');';
            peek() =~ /^(?:eof|end|else|elseif|until)$/ or bad('nach return folgt noch etwas');
            last;
        }
        $o .= at_() . statement();
    }
    pop @scope; $o;
}
sub statement {
    my $k = peek();
    if ($k eq ';') { $pos++; return '' }
    if ($k eq 'break') { $pos++; return 'last;' }
    if ($k eq 'do') { $pos++; my $b = block(); take('end'); return "for (1) {$b}" }
    if ($k eq 'while') { $pos++; my $c = expr(); take('do'); my $b = block(); take('end'); return "while (Lua::t($c->[0])) {$b}" }
    if ($k eq 'if') {
        my $o = ''; my $w = 'if';
        do { $pos++; my $c = expr(); take('then'); $o .= "$w (Lua::t($c->[0])) {" . block() . "\n}"; $w = ' elsif' } while peek() eq 'elseif';
        $o .= ' else {' . block() . "\n}" if try_('else');
        take('end'); return $o;
    }
    if ($k eq 'for') {
        $pos++; my @n = (take('name')); push @n, take('name') while try_(',');
        if (@n == 1 && try_('=')) {
            my $a = expr(); take(','); my $b = expr(); my $s = try_(',') ? expr() : ['1'];
            take('do'); push @scope, {}; my $v = declare($n[0]); my $body = block(); pop @scope; take('end');
            my $i = '$i' . ++$uid;
            return "{ my (\$a$uid, \$b$uid, \$s$uid) = (Lua::num($a->[0]), Lua::num($b->[0]), Lua::num($s->[0])); for (my $i = \$a$uid; \$s$uid > 0 ? $i <= \$b$uid : $i >= \$b$uid; $i += \$s$uid) { my $v = $i; $body\n} }";
        }
        take('in'); my @e = exprs(); take('do');
        push @scope, {}; my @v = map { declare($_) } @n; my $body = block(); pop @scope; take('end');
        my $u = ++$uid;
        return "{ my (\$f$u, \$s$u, \$c$u) = (" . args(@e) . "); while (1) { my (" . join(', ', @v) . ") = Lua::call(\$f$u, \$s$u, \$c$u); last unless defined $v[0]; \$c$u = $v[0]; $body\n} }";
    }
    if ($k eq 'function') {
        $pos++; my $n = take('name'); my $target;
        if (peek() eq '.') {
            my $o = name($n); my $last;
            while (try_('.')) { $o = "Lua::get($o, $last)" if $last; $last = str(take('name')) }
            return "Lua::set($o, $last, " . func() . ');';
        }
        my $l = find($n);
        return "$l = " . func() . ';' if $l;
        $WRITTEN{$n} = "$file:" . line(); return "\$Lua::G{$n} = " . func() . ';';
    }
    if ($k eq 'local') {
        $pos++;
        if (try_('function')) { my $v = declare(take('name')); return "my $v; $v = " . func() . ';' }
        my @n = (take('name')); push @n, take('name') while try_(',');
        my @e = try_('=') ? exprs() : ();
        my $r = args(@e); my @v = map { declare($_) } @n;
        return 'my (' . join(', ', @v) . ") = ($r);";
    }
    # Zuweisung oder Aufruf
    my @l = (suffixed());
    if (peek() eq '=' || peek() eq ',') {
        push @l, suffixed() while try_(',');
        take('='); my @e = exprs(); my $u = ++$uid; my $o = "{ my \@r$u = (" . args(@e) . ');'; my $i = 0;
        for my $x (@l) {
            my $v = "\$r$u" . '[' . $i++ . ']';
            if ($x->[1] eq 'index') { $o .= "Lua::set($x->[2], $x->[3], $v);" }
            elsif ($x->[1] eq 'name') { my $s = find($x->[2]); $WRITTEN{ $x->[2] } //= "$file:" . line() unless $s; delete $READ{ $x->[2] }{ $x->[3] } if !$s; $o .= ($s // "\$Lua::G{$x->[2]}") . " = $v;" }
            else { bad('Zuweisung an einen Aufruf') }
        }
        return "$o }";
    }
    $l[0][1] eq 'call' or bad('Anweisung erwartet');
    return "$l[0][2];";
}
sub func {
    take('('); push @scope, {}; my (@p, $va);
    while (peek() ne ')') { if (try_('...')) { $va = 1; last } push @p, declare(take('name')); last unless try_(',') }
    take(')'); $scope[-1]{'...'} = '@va' if $va;
    my $b = block(); pop @scope; take('end');
    'sub { my (' . join(', ', @p) . ($va ? (@p ? ', ' : '') . '@va' : '') . ") = \@_; $b\nreturn }";
}
# Ausdruck: [Wert, Art, ...]. Aufrufe behalten in [2] die Fassung mit mehreren Werten.
sub exprs { my @e = (expr()); push @e, expr() while try_(','); @e }
sub args { my @e = @_; return '' unless @e; my $l = pop @e; join ', ', (map { $_->[0] } @e), ($l->[1] && ($l->[1] eq 'call' || $l->[1] eq 'va') ? $l->[2] : $l->[0]) }
my %prec = ('or' => 1, 'and' => 2, '<' => 3, '>' => 3, '<=' => 3, '>=' => 3, '==' => 3, '~=' => 3, '..' => 4, '+' => 5, '-' => 5, '*' => 6, '/' => 6, '%' => 6, '^' => 8);
sub expr {
    my $min = shift // 0;
    my $l;
    if (try_('not')) { $l = ['Lua::B(!Lua::t(' . expr(7)->[0] . '))'] }
    elsif (try_('-')) { $l = ['(-Lua::num(' . expr(7)->[0] . '))'] }
    elsif (try_('#')) { $l = ['Lua::len(' . expr(7)->[0] . ')'] }
    else { $l = simple() }
    while (my $p = $prec{ peek() }) {
        last if $p <= $min;
        my $op = $tok[ $pos++ ][0];
        my $r = expr($op eq '..' || $op eq '^' ? $p - 1 : $p)->[0]; my $a = $l->[0];
        my $u = ++$uid;
        $l = [ $op eq 'and' ? "do { my \$x$u = $a; Lua::t(\$x$u) ? $r : \$x$u }"
             : $op eq 'or'  ? "do { my \$x$u = $a; Lua::t(\$x$u) ? \$x$u : $r }"
             : $op eq '==' ? "Lua::eq_($a, $r)" : $op eq '~=' ? "Lua::B(!Lua::t(Lua::eq_($a, $r)))"
             : $op eq '<' ? "Lua::lt($a, $r)" : $op eq '>' ? "Lua::lt(reverse($a, $r))"
             : $op eq '<=' ? "Lua::le($a, $r)" : $op eq '>=' ? "Lua::le(reverse($a, $r))"
             : $op eq '..' ? "Lua::S(Lua::cat($a, $r))" : $op eq '%' ? "Lua::modulo($a, $r)"
             : '(Lua::num(' . $a . ') ' . ($op eq '^' ? '**' : $op) . " Lua::num($r))" ];
    }
    $l;
}
sub name { my $n = shift; my $l = find($n); return $l if $l; $READ{$n}{ "$file:" . line() } = 1; "\$Lua::G{$n}" }
sub simple {
    my $k = peek();
    return ['undef'] if try_('nil');
    return ['$Lua::T'] if try_('true');
    return ['$Lua::F'] if try_('false');
    if ($k eq 'number') { return [ $tok[ $pos++ ][1] ] }
    if ($k eq 'string') { return [ str($tok[ $pos++ ][1]) ] }
    if ($k eq '...') { $pos++; find('...') or bad('... außerhalb einer Funktion mit ...'); return ['$va[0]', 'va', '@va'] }
    if ($k eq 'function') { $pos++; return [ func() ] }
    return tablec() if $k eq '{';
    suffixed();
}
sub tablec {
    take('{'); my (@pos, $o); my $u = ++$uid; $o = '';
    until (peek() eq '}') {
        if (peek() eq '[') { $pos++; my $k = expr(); take(']'); take('='); my $v = expr(); $o .= "Lua::set(\$t$u, $k->[0], $v->[0]);" }
        elsif (peek() eq 'name' && $tok[ $pos + 1 ][0] eq '=') { my $n = take('name'); $pos++; my $v = expr(); $o .= "Lua::set(\$t$u, " . str($n) . ", $v->[0]);" }
        else { push @pos, expr() }
        last unless try_(',') || try_(';');
    }
    take('}');
    ["do { my \$t$u = Lua::list(" . args(@pos) . "); $o \$t$u }"];
}
sub suffixed {
    my $e;
    if (try_('(')) { $e = [ expr()->[0], 'paren' ]; take(')') }
    else { my $where = "$file:" . line(); my $n = take('name'); $e = [ name($n), 'name', $n, $where ] }
    while (1) {
        my $k = peek();
        if ($k eq '.') { $pos++; my $n = str(take('name')); $e = [ "Lua::get($e->[0], $n)", 'index', $e->[0], $n ] }
        elsif ($k eq '[') { $pos++; my $i = expr()->[0]; take(']'); $e = [ "Lua::get($e->[0], $i)", 'index', $e->[0], $i ] }
        elsif ($k eq '(') { $pos++; my @a = peek() eq ')' ? () : exprs(); take(')'); my $c = "Lua::call($e->[0]" . (@a ? ', ' . args(@a) : '') . ')'; $e = [ "Lua::f1($c)", 'call', $c ] }
        else { last }
    }
    $e;
}
sub compile {
    my ($src, $name) = @_;
    local $file = $name; @tok = @{ lex($src, $name) }; $pos = 0; @scope = ();
    my $b = block(); peek() eq 'eof' or bad('Ende der Datei erwartet');
    $b;
}
sub load_ {
    my ($src, $name) = @_;
    my $code = compile($src, $name);
    my $f = eval "package LuaRun; no strict; no warnings; sub { $code\nreturn }" or die "$name: Übersetzung: $@";
    $f;
}

# ------------------------------------------------------------- Bibliothek
sub setup {
    require POSIX;
    %G = ();
    my %m = (floor => sub { POSIX::floor(num($_[0])) }, ceil => sub { POSIX::ceil(num($_[0])) }, abs => sub { abs num($_[0]) }, sqrt => sub { sqrt num($_[0]) },
        max => sub { my $m = num(shift); for (@_) { $m = $_ if num($_) > $m } $m }, min => sub { my $m = num(shift); for (@_) { $m = $_ if num($_) < $m } $m });
    my %t = (
        insert => sub { my $t = shift; my $n = len($t); if (@_ == 1) { set($t, $n + 1, $_[0]) } else { my ($p, $v) = @_; for (my $i = $n; $i >= $p; $i--) { set($t, $i + 1, get($t, $i)) } set($t, $p, $v) } return },
        remove => sub { my ($t, $p) = @_; my $n = len($t); return if !$n; $p //= $n; my $v = get($t, $p); for (my $i = $p; $i < $n; $i++) { set($t, $i, get($t, $i + 1)) } set($t, $n, undef) if $p <= $n; $v },
        concat => sub { my ($t, $s) = @_; S(join P($s // ''), map { cat(get($t, $_)) } 1 .. len($t)) },
        sort => sub { my ($t, $f) = @_; my @v = map { get($t, $_) } 1 .. len($t); @v = sort { t(f1(call($f, $a, $b))) ? -1 : t(f1(call($f, $b, $a))) ? 1 : 0 } @v; my $i = 0; set($t, ++$i, $_) for @v; return },
    );
    my %s = (
        lower => sub { S(lc P($_[0])) }, sub => sub { my ($s, $a, $b) = (P($_[0]), $_[1], $_[2] // -1); my $n = length $s; $a = $n + $a + 1 if $a < 0; $a = 1 if $a < 1; $b = $n + $b + 1 if $b < 0; $b = $n if $b > $n; S($a > $b ? '' : substr $s, $a - 1, $b - $a + 1) },
        find => sub { my ($s, $p, $i, $plain) = (P($_[0]), P($_[1]), $_[2] // 1, $_[3]); t($plain) or fail('string.find nur mit plain = true geprüft'); my $x = index $s, $p, $i - 1; $x < 0 ? undef : ($x + 1, $x + length $p) },
        gsub => sub { my ($s, $p, $r) = map { P($_) } @_; $p =~ /^\w+\$$/ or fail('string.gsub nur für einfache Endungen geprüft'); my $n = $s =~ s/$p/$r/; (S($s), $n ? 1 : 0) },
        format => sub { S(sprintf P($_[0]), map { P($_) } @_[1 .. $#_]) },
    );
    my $lib = sub { my %h = @_; my $t = table(); set($t, S($_), $h{$_}) for keys %h; $t };
    @G{qw(math table string)} = ($lib->(%m), $lib->(%t), $lib->(%s));
    $G{type} = sub { S(type($_[0])) };
    $G{tostring} = sub { my $v = $_[0]; my $y = type($v); S($y eq 'nil' ? 'nil' : $y eq 'boolean' ? ($$v ? 'true' : 'false') : ref $v ? "$y" : P($v)) };
    $G{tonumber} = sub { my $v = P($_[0] // ''); $v =~ /^\s*-?(?:\d+\.?\d*|\.\d+)\s*$/ ? 0 + $v : undef };
    $G{ipairs} = sub { my $t = $_[0]; ref $t eq 'LuaTable' or fail('ipairs auf ' . type($t)); (sub { my $i = $_[1] + 1; my $v = get($t, $i); defined $v ? ($i, $v) : undef }, $t, 0) };
    $G{pairs} = sub { my $t = $_[0]; ref $t eq 'LuaTable' or fail('pairs auf ' . type($t)); my @k = reverse sort keys %{ $t->{h} }; (sub { while (@k) { my $k = shift @k; return ($t->{k}{$k}, $t->{h}{$k}) if exists $t->{h}{$k} } undef }, $t, undef) };
    $G{pcall} = sub { my $f = shift; my @a = @_; my @r = eval { call($f, @a) }; $@ ? ($F, S($@)) : ($T, @r) };
    tie my %all, 'LuaGlobals'; $G{_G} = bless { h => \%all, k => {} }, 'LuaTable';
}
package LuaGlobals;
sub TIEHASH { bless {}, shift }
sub STORE { my ($s, $k, $v) = @_; $k =~ s/^\x01//; $Lua::G{$k} = $v }
sub FETCH { my ($s, $k) = @_; $k =~ s/^\x01//; $Lua::G{$k} }
sub EXISTS { my ($s, $k) = @_; $k =~ s/^\x01//; exists $Lua::G{$k} }
1;
