# Sonde de la demo moteur : 4 phases (arret, marche a droite, marche + sauts, marche a gauche).
# Ecrit dans PROBE_OUT les compteurs par phase et des captures dans PROBE_SHOT_*.png.
catch { set throttle off }
catch { set mute on }
proc demo_rd32 {a} { expr {[peek $a] | ([peek [expr {$a+1}]] << 8) | ([peek [expr {$a+2}]] << 16) | ([peek [expr {$a+3}]] << 24)} }
set names {vbl ticks pres full idle vwait fwait rest}
proc demo_snap {} { global names; set r {}; set i 0; foreach n $names { lappend r [demo_rd32 [expr {0xC000 + 4*$i}]]; incr i }; return $r }
set phases {{arret 300 0x00} {droite 300 0x80} {droite_sauts 300 0x81} {gauche 200 0x10}}
set f 0; set ready 0; set ph 0; set pf 0; set prev {}; set out {}
proc demo_step {} {
    global f ready ph pf prev out phases names
    incr f
    if {!$ready} {
        if {[peek 0xC0FF] == 0xA5 && $f > 60} { set ready 1; set prev [demo_snap]; set pf 0 }
        if {$f > 3000} { demo_finish "ECHEC : demo pas prete" }
        after frame demo_step; return
    }
    set p [lindex $phases $ph]; set keys [lindex $p 2]
    incr pf
    if {$keys & 0x80} { keymatrixdown 8 0x80 } else { keymatrixup 8 0x80 }
    if {$keys & 0x10} { keymatrixdown 8 0x10 } else { keymatrixup 8 0x10 }
    if {$keys & 0x01} { if {($pf % 40) < 3} { keymatrixdown 8 0x01 } else { keymatrixup 8 0x01 } }
    if {$pf == 150} { screenshot "$::env(PROBE_SHOT)_[lindex $p 0].png" }
    if {$pf >= [lindex $p 1]} {
        set now [demo_snap]; set d {}
        foreach a $now b $prev { lappend d [expr {$a - $b}] }
        lappend out [list [lindex $p 0] $d]
        set prev $now; set pf 0; incr ph
        if {$ph >= [llength $phases]} { demo_finish OK; return }
    }
    after frame demo_step
}
proc demo_finish {st} {
    global out names
    set hz [expr {([vdpreg 9] & 2) ? 50 : 60}]
    set fc [expr {3579545.0 / $hz}]
    set o [open $::env(PROBE_OUT) w]
    puts $o "demo moteur : $st ; frequence=${hz}Hz R1=[format %02X [vdpreg 1]] R8=[format %02X [vdpreg 8]] R9=[format %02X [vdpreg 9]]"
    puts $o "cycles estimes par tour de boucle : attente_rien=103 attente_VDP(CE)=190 attente_bascule=86"
    foreach e $out {
        lassign [lindex $e 1] vbl ticks pres full idle vwait fwait rest
        if {$vbl == 0} { set vbl 1 }
        set tot [expr {$vbl * $fc}]
        puts $o [format "phase %-13s VBlank=%d ticks=%d presentations=%d (%.1f/s) recopies_decor=%d restaurations=%d | temps : rien_a_faire=%.0f%% attente_VDP=%.0f%% attente_bascule=%.0f%% reste(CPU logique+glue+BIOS)=%.0f%%" \
            [lindex $e 0] $vbl $ticks $pres [expr {$pres * $hz / double($vbl)}] $full $rest \
            [expr {100*$idle*103/$tot}] [expr {100*$vwait*190/$tot}] [expr {100*$fwait*86/$tot}] \
            [expr {100 - 100*($idle*103 + $vwait*190 + $fwait*86)/$tot}]]
    }
    foreach {nm base} {page0 0x00000 page1 0x08000 page2 0x10000 page3 0x18000} {
        set nz 0
        for {set i 0} {$i < 24576} {incr i 61} { if {[debug read VRAM [expr {$base + $i}]] != 0} { incr nz } }
        puts $o "octets_non_nuls_echantillon $nm=$nz/403"
    }
    set pl {}; for {set i 0} {$i < 8} {incr i} { lappend pl [format %02X [debug read {VDP palette} $i]] }
    puts $o "palette(8 premiers octets)=$pl  rom_8000=[format %02X [peek 0x8000]] rom_A000=[format %02X [peek 0xA000]] ROM_bg_debut=[format %02X [peek 0x4820]]"
    close $o
    exit
}
after frame demo_step
