# Sauvegarde de l'etat video SMS vu par le shim aux images 1000 et 1100 (a charger avec un -script supplementaire) : registres, defilement, table de noms, SAT,
# palette (CRAM), stocks de tuiles brut ($18000) et recolore ($1C000). Sortie : PROBE_OUT.dump<image>, une ligne "nom hexadecimal" par bloc.
set ds_f 0
proc ds_hex {data} { return [binary encode hex $data] }
proc ds_step {} {
    global ds_f
    incr ds_f
    if {$ds_f == 1000 || $ds_f == 1100} {
        if {[catch {
            set o [open "$::env(PROBE_OUT).dump$ds_f" w]
            puts $o "regs [ds_hex [debug read_block memory 0xf010 16]]"
            puts $o "scroll [ds_hex [debug read_block memory 0xf081 2]]"
            puts $o "cram [ds_hex [debug read_block memory 0xf020 32]]"
            puts $o "names [ds_hex [debug read_block memory 0xf100 1792]]"
            puts $o "sat [ds_hex [debug read_block memory 0xf800 256]]"
            puts $o "raw [ds_hex [debug read_block VRAM 0x18000 14336]]"
            puts $o "rec [ds_hex [debug read_block VRAM 0x1c000 14336]]"
            close $o
        } err]} { puts stderr "dump: $err" }
    }
    after frame ds_step
}
after frame ds_step
