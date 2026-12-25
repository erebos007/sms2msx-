; Banques de la cartouche et segments de RAM. Le jeu SMS voit toujours ses banques de 16 Ko.
; Cartouche Konami SCC : banque 0 = demarrage, 1 a N = banques SMS 0 a N-1, ensuite le moteur et les donnees.
; A definir, en RAM : BANQUE2 (copie du registre $FFFF de la SMS), P1 et P2 (banques physiques en pages 1 et 2),
; SEG_JEU et SEG_DECOR (segments de la page 0 : code du jeu, donnees du moteur), SEG (celui en place).
; Autre mapper : ne changer que m4_bank et page1_a.

; Banque SMS A en $8000. Preserve tout.
        defs $0100-$
msx_bank_a:
        ld   (BANQUE2),a
        push af
        inc  a
        call m4_bank
        pop  af
        ret
; Page 0 : donnees du decor pour le moteur, ou code du jeu.
seg_decor:
        ld   a,(SEG_DECOR)
seg_a:  ld   (SEG),a
        out  ($FC),a
        ret
seg_jeu:
        ld   a,(SEG_JEU)
        jr   seg_a
; Banque physique A en $8000. Ne detruit que AF.
; Mapper Konami SCC (« konami5 ») : fenetres de 8 Ko, registres $5000, $7000, $9000 et $B000. Les numeros du programme
; restent ceux de banques de 16 Ko. P1 et P2 sont ecrits d'abord : une interruption entre deux registres les remet tous.
m4_bank:
        ld   (P2),a
        add  a,a
        ld   ($9000),a
        inc  a
        ld   ($B000),a
        ret
page1:
        ld   (P1),a
page1_a:
        add  a,a
        ld   ($5000),a
        inc  a
        ld   ($7000),a
        ret
