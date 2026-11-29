# B020 — independently verified static contracts
OWNER B; STATUS STATIC_VERIFIED_PARTIAL; base B019 6d66ccab74840437187187aa84cad216e5572698
Actual container SHA256 ROM 4e18938c4274266da1cdf352ef5b9b80b3050af662f283ec7c12bbd9bab65310. Actual verify_b019.py output: PASS 12 range hashes; 65536 modular movement model cases.
2B96: LD A,(C110); DEC A; RET NZ; LD A,(C8C2); OR A; JP Z,2BE5. Read C11C, return if zero. 2BA8 sequence 2a1cc111feff19221cc1: add FFFE modulo 65536. High byte >=63h displays 99; otherwise convert via 2BCD. Init 2C21: 210064221cc1c9. Cadence not verified.
1E94: DE=C116, HL=1EB2, C=3*C modulo 256, B=0, ADD HL,BC; ADD then ADC twice, DAA each byte, store low to high. Table entries 0,1,50,100,3000,5000,8000,10000,20000,200.
4219 active guard and CALL0B8C with IX=C400, RET NC; sound8E; type2 C11C+=1400; type3 C486+=10 and C2A8=1; type4 C2A9=1; clear state and active.
42CA: index=(timer*4 mod256)+selector (16-bit addition); integer X=origin29+table[index], Y=origin2B+table[index+2]; increment timer, RET C if <40h, else increment phase and reset timer. Table SHA256 c06e0be858a5755c10d0aede7efe3190c96e905389145a237bde1cd64b87c731; last record F8 08 00 00.
0E62: state03, C295=4,C296=0; probe 0744 at X,Y-40; AND E0 nonzero selects FD80; else C2A9 zero selects FC80, nonzero FC00; write +0D/+0E, sound86. This is a jump modifier, not proof of spring identity or egg interaction.
No new dynamic test. Earlier unsupported execution claims must not be used as evidence. NEXT: identify spring dispatch and egg interaction, indirect flag readers. No ROM committed.