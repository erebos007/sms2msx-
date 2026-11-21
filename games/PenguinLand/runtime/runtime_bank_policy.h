#ifndef PENGUINLAND_RUNTIME_BANK_POLICY_H
#define PENGUINLAND_RUNTIME_BANK_POLICY_H
/* Optional runtime placement for large cartridge ports: the mutable PNT
 * scheduler, dirty queue and chunk planner may live in bank 4, always
 * called OUTSIDE VBlank. The default (ROM2/host) remains unbanked.
 * No bank switching is permitted inside an active VDP transaction.
 */
#ifdef PL_MUTABLE_BANKED
#define PL_RUNTIME_ABI __banked
#else
#define PL_RUNTIME_ABI
#endif
#endif
