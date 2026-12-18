# Banc d'essai VDP : attend le marqueur DONE en $C100, puis ecrit les resultats par phase dans PROBE_OUT (texte seulement, valeurs en decimal et en hexadecimal).
catch { set throttle off }
catch { set mute on }
set bench_f 0
proc bench_byte {a} { return [debug read memory $a] }
proc bench_word {a} { return [expr {[debug read memory $a] | ([debug read memory [expr {$a + 1}]] << 8)}] }
proc bench_step {} {
    global bench_f
    incr bench_f
    set hx ""
    set ok 1
    set want {68 79 78 69}
    set i 0
    foreach a {0xC100 0xC101 0xC102 0xC103} {
        set v [bench_byte $a]
        append hx [format %02X $v]
        if {$v != [lindex $want $i]} { set ok 0 }
        incr i
    }
    if {$ok || $bench_f > 6000} {
        set o [open $::env(PROBE_OUT) w]
        puts $o "banc VDP : images openMSX=$bench_f termine=$ok marqueur_hex=$hx (attendu 444F4E45)"
        set names {"3 px/image, 0 sprite" "3 px/image, 8 sprites" "3 px/image, 16 sprites" "6 px/image, 0 sprite"}
        for {set i 0} {$i < 4} {incr i} {
            set b [expr {0xC000 + 4 * $i}]
            puts $o "phase [expr {$i + 1}] ([lindex $names $i]) : lots_debordant_l_image=[bench_word $b] tours_attente_CE=[bench_word [expr {$b + 2}]]"
        }
        set st ""
        foreach a {0xC0F0 0xC0F1 0xC0F2 0xC0F3 0xC0F4 0xC0F5 0xC0F6 0xC0F7} { append st [format %02X [bench_byte $a]] " " }
        puts $o "variables C0F0..C0F7 (hex) : $st"
        puts $o "R1=[format %02X [vdpreg 1]] R2=[format %02X [vdpreg 2]] R8=[format %02X [vdpreg 8]] R9=[format %02X [vdpreg 9]] R18=[format %02X [vdpreg 18]]"
        close $o
        exit
    }
    after frame bench_step
}
after frame bench_step
