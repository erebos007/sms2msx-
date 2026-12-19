"""Build the general-mode source-transfer scheduler from GNG14K."""
import argparse
from pathlib import Path
import hashlib

from build_sprite_stage import assemble, HERE


def build(base, output, profile='ready', extra=False):
    assert profile in ('ready', 'logical', 'catch-up')
    assert not extra or profile == 'logical'
    cart = bytearray(base.read_bytes())
    assert hashlib.sha256(cart).hexdigest() == 'bc3b550d528272f149b750a71f298a21b496ff330964951010f98d895b193640'
    source = {
        'ready': 'source_queue_ready.asm',
        'logical': 'source_queue_logical.asm',
        'catch-up': 'source_queue_cadence.asm',
    }[profile]
    code, symbols = assemble(HERE / source, ['-DEXTRA_C800=1'] if extra else [])
    assert len(code) <= 0x7ff0 - 0x7fab
    assert cart[0x7fab:0x7fab+len(code)] == b'\xff' * len(code)
    cart[0x7fab:0x7fab+len(code)] = code
    resident = 0xa0 - 0xe800

    def hook(address, expected, opcode, label):
        offset = resident + address
        assert cart[offset:offset+3] == bytes.fromhex(expected)
        cart[offset:offset+3] = bytes([opcode]) + symbols[label].to_bytes(2, 'little')

    hook(0xfaa4, 'c36f76', 0xc3, 'stamp_tick')
    hook(0xfab5, 'cda006', 0xcd, 'service_skip')
    if profile != 'catch-up':
        if profile == 'ready':
            helper, hs = assemble(HERE / 'source_queue_irq_helpers.asm', [f'-DSERVICE_SKIP={symbols["service_skip"]}'])
            assert len(helper) <= 0x399 - 0x37f
            at = 0x40000 + 0x37c
            assert cart[at:at+3] == bytes.fromhex('c39903')
            assert cart[at+3:at+29] == bytes.fromhex('d3bf3e8ad3bf3a37c0ed44d3bf3e88d3bf3a3bc0d3bf3e89d3bf')
            cart[at+3:at+3+len(helper)] = helper
            # Replace only the normal wait block; shift resume_mode by three
            # bytes into its existing padding, leave spell helpers fixed.
            at = resident + 0xfabf
            assert cart[at:at+27] == bytes.fromhex('d7eff3cda006fb2170e734c38c0c3a6fe7b7c4f6e7c30806000000')
            normal_ready = hs['normal_ready'].to_bytes(2, 'little')
            finish_normal = hs['finish_normal'].to_bytes(2, 'little')
            normal = b'\xd7\xcd' + normal_ready + b'\xef\xf3\xcd' + finish_normal + bytes.fromhex('fb2170e734c38c0c')
            assert len(normal) == 17
            resume_mode = cart[at+14:at+24]
            cart[at:at+27] = normal + resume_mode
            assert cart[resident+0xfa66:resident+0xfa69] == bytes.fromhex('c3cdfa')
            cart[resident+0xfa66:resident+0xfa69] = bytes.fromhex('c3d0fa')
        else:
            hook(0xfac2, 'cda006', 0xcd, 'service_skip')
        offset = 0x40000 + 0x3b9
        assert cart[offset:offset+3] == bytes.fromhex('cd8406')
        cart[offset:offset+3] = b'\xcd' + symbols['irq_service'].to_bytes(2, 'little')
        leave, _ = assemble(HERE / 'wide_deferred_leave.asm', ['-DGNG_LOGICAL_QUEUE=1'])
        at = 33*16384+0x2c80
        assert cart[at:at+39] == bytes.fromhex('3a4be7b7c83a6ae7fe022003cd06a4af326ae7324be73e04d3993e80d3993e06d3993e82d399c9')
        assert cart[at+39:at+len(leave)] == b'\xff' * (len(leave)-39)
        cart[at:at+len(leave)] = leave
    output.write_bytes(cart)
    print(len(code), hashlib.sha256(cart).hexdigest(), {k: hex(v) for k, v in symbols.items() if k in ('stamp_tick', 'service_skip', 'service_source')})


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('base', type=Path)
    parser.add_argument('output', type=Path)
    profiles = parser.add_mutually_exclusive_group()
    profiles.add_argument('--ready', action='store_const', const='ready', dest='profile')
    profiles.add_argument('--logical', action='store_const', const='logical', dest='profile')
    profiles.add_argument('--catch-up', action='store_const', const='catch-up', dest='profile')
    parser.set_defaults(profile='ready')
    parser.add_argument('--extra-c800', action='store_true')
    args = parser.parse_args()
    build(args.base, args.output, args.profile, args.extra_c800)
