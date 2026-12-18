# Banc d'essai VDP : attend le marqueur DONE en $C100, puis ecrit les resultats par phase dans PROBE_OUT.
catch { set throttle off }
catch { set mute on }
set bench_f 0
proc bench_word {a} { return [expr {[debug read memory $a] | ([debug read memory [expr {$a + 1}]] << 8)}] }
proc bench_step {} {
    global bench_f
    incr bench_f
    set m ""
    foreach a {0xC100 0xC101 0xC102 0xC103} { append m [format %c [debug read memory $a]] }
    if {$m eq "DONE" || $bench_f > 6000} {
        set o [open $::env(PROBE_OUT) w]
        puts $o "banc VDP : images openMSX=$bench_f marqueur=$m"
        set names {"3 px/image, 0 sprite" "3 px/image, 8 sprites" "3 px/image, 16 sprites" "6 px/image, 0 sprite"}
        for {set i 0} {$i < 4} {incr i} {
            set b [expr {0xC000 + 4 * $i}]
            puts $o "phase [expr {$i + 1}] ([lindex $names $i]) : lots_debordant_l_image=[bench_word $b] tours_attente_CE=[bench_word [expr {$b + 2}]]"
        }
        close $o
        exit
    }
    after frame bench_step
}
after frame bench_step
