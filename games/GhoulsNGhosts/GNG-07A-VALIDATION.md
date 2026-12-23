# GNG-07A — Direct special-form sprite conversion

First-directory poses 64–69 and 71–74 now decode original SMS planes and map to existing special-form target inks before a single 16-pixel row reduction. Source index 1 maps to opaque ink 14, consistent with the existing outline policy. Other poses and second-directory native indices are unchanged. No gameplay ASM changes.

Build: GNG_SCROLL_STRIPE=48 GNG_SCROLL_OVERLAP=1 GNG_PRESENT_CAP=5; private SMS v1.2. SHA256 60602ac788fed872430dfe4d9fa64761f340c37636d6cf95196e744fd8cf103b. Local build PASS, spells.py six casts PASS with identical counts to GNG-06R, verify.py PASS (115 IRQ/2s, 14 extra VBlanks/18s). Nonfatal ALSA warnings. Source blob verified against local hash. Whole tree identity not independently established.

Experimental candidate: visual fidelity, scanline pressure in actual special-form gameplay, later-zone palettes and charge animation remain unqualified. Existing palette assignments are retained rather than asserted accurate. No ROM published to GitHub. No original Z80 defect identified.
