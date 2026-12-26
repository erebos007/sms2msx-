; Timbres ronds de la SCC : ondes, puis volumes par attenuation. Fait par tools/son/timbres_scc.py, ne pas modifier ici.
sc_ondes:
        ; note 1 (melodie)
        defb 42,106,127,111,84,67,62,59,51,41,35,33,28,20,10,3
        defb 253,246,236,228,223,221,215,205,197,194,189,172,145,129,150,214
        ; note 2 (basse)
        defb 22,63,96,118,127,125,115,100,83,68,56,45,36,27,17,6
        defb 250,239,229,220,211,200,188,173,156,141,131,129,138,160,193,234
        ; note 3 (accompagnement)
        defb 32,87,120,127,113,90,70,58,56,58,57,50,37,23,11,3
        defb 253,245,233,219,206,199,198,200,198,186,166,143,129,136,169,224
        ; note 1, une octave dessous
        defb 16,46,73,95,112,123,127,125,118,107,92,76,59,42,25,8
        defb 248,231,214,197,180,164,149,138,131,129,133,144,161,183,210,240
sn_scc_table:
        defb 15,15,15,12,10,8,6,5,4,3,2,2,2,1,1,0   ; note 1 (melodie)
        defb 15,15,15,13,10,8,6,5,4,3,3,2,2,1,1,0   ; note 2 (basse)
        defb 15,13,10,8,7,5,4,3,3,2,2,1,1,1,1,0   ; note 3 (accompagnement)
        defb 15,13,10,8,7,5,4,3,3,2,2,1,1,1,1,0   ; note 1, une octave dessous
        defb 15,13,10,8,7,5,4,3,3,2,2,1,1,1,1,0   ; note 2, une octave dessous
