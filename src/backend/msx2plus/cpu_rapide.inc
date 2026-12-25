; Mode 5,37 MHz des MSX2+ Panasonic (FS-A1FX, FS-A1WX, FS-A1WSX). ASM Z80, rien de propre a un jeu.
; Sur toute autre machine, rien ne change : le port $41 n'y repond pas.
;
; Le programme calcule plus vite, mais la machine espace alors de 8 us les ecritures au VDP, contre 5 pour un OUTI a
; 3,58 MHz : passer en lent pour les gros envois. La puce FM demande aussi ses delais : le pilote de son tourne en lent.
;
; Definir CPU_RAPIDE avant sms_irq.inc : l'interruption passe en lent pour la musique, puis en rapide. Le mode rapide
; commence donc a la premiere interruption.
;
;   cpu_cherche  a appeler une fois. Choisit le port etendu de Panasonic s'il a le mode rapide, sinon aucun. Detruit AF
;   cpu_lent, cpu_vite  preservent tout

cpu_cherche:
        ld   a,8                ; Panasonic : relu complemente
        out  ($40),a
        in   a,($40)
        cp   $F7
        jr   nz,cpu_non
        in   a,($41)
        bit  2,a                ; 0 = mode rapide present ; absent des turbo R
        jr   z,cpu_lent
cpu_non:
        xor  a
        out  ($40),a
cpu_lent:
        push af
        ld   a,1
        out  ($41),a
        pop  af
        ret
cpu_vite:
        push af
        xor  a
        out  ($41),a
        pop  af
        ret
