; Table de sauts des acces au VDP, a la manette et au son d'un jeu SMS reassemble : 4 octets par acces, dans l'ordre de
; HANDLERS (tools/mode4/acces_vdp.py), le son en dernier. Adresse multiple de 256. Routines : sms_ports.inc.

sauts:
        jp   h_ctrl_a
        nop
        jp   h_data_a
        nop
        jp   h_outc_a
        nop
        jp   h_outc_b
        nop
        jp   h_outc_d
        nop
        jp   h_outc_e
        nop
        jp   h_outc_h
        nop
        jp   h_outc_l
        nop
        jp   h_outi
        nop
        jp   h_outd
        nop
        jp   h_otir
        nop
        jp   h_in_stat
        nop
        jp   h_in_data
        nop
        jp   h_in_pad1
        nop
        jp   h_in_pad2
        nop
        jp   h_inc_a
        nop
        jp   h_inc_l
        nop
        jp   h_inc_c
        nop
        jp   rx                 ; irq : plus utilise
        nop
        jp   rx                 ; nop
        nop
h_son:  jp   rx                 ; son : voir msx_rst0
        nop
