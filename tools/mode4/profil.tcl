# Releve de l'endroit ou se trouve le Z80, a intervalles fixes : lance par profil.sh, apres le script du jeu.
# Le script du jeu tient a jour ::tk, le numero du pas. PROFIL_DE, PROFIL_A : pas mesures ; PROFIL_BANQUE : octet de RAM qui dit
# quelle banque est en $4000.
array set ::pf {}; set ::pf_fini 0
proc profil {} {
    if {$::tk >= $::env(PROFIL_DE) && $::tk < $::env(PROFIL_A)} {
        set p [reg pc]; set b 0
        if {$p >= 0x4000 && $p < 0x8000} { set b [debug read memory $::env(PROFIL_BANQUE)] }
        incr ::pf($b,$p)
    } elseif {$::tk >= $::env(PROFIL_A) && !$::pf_fini} {
        set ::pf_fini 1; set f [open $::env(PROFIL_SORTIE) w]
        foreach k [array names ::pf] { puts $f "$k,$::pf($k)" }
        close $f; exit
    }
    after time 0.000237 profil
}
after time 1 profil
