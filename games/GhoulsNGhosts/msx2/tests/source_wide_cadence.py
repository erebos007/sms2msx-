"""Probe source SMS actor and transfer-queue cadence at the logical tick.

Usage: source_wide_cadence.py SMS ZONE TICKS PREFIX [--rng-fixture]
GEARSYSTEM_BIN may select the local Gearsystem executable (Windows or Linux).
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import queue
import subprocess
import tempfile
import threading
import time

from test_charge_reference import Gear


class SourceGear(Gear):
    """Use a pipe-reader thread on both hosts, including Windows."""

    def __init__(self, work, rom):
        env = dict(os.environ, XDG_CONFIG_HOME=work, XDG_DATA_HOME=work,
                   XDG_CACHE_HOME=work, SDL_AUDIODRIVER='dummy')
        options = {}
        if os.name == 'nt':
            env.update(APPDATA=work, LOCALAPPDATA=work)
            options['creationflags'] = subprocess.CREATE_NO_WINDOW
        self.p = subprocess.Popen(
            [os.environ.get('GEARSYSTEM_BIN', 'gearsystem'), '--headless', '--mcp-stdio'],
            stdin=subprocess.PIPE, stdout=subprocess.PIPE, env=env, **options)
        self.responses = queue.Queue()
        threading.Thread(target=self.read_responses, daemon=True).start()
        self.i = 0
        self.call('initialize', dict(protocolVersion='2025-11-25', capabilities={},
                                     clientInfo=dict(name='gng-source-cadence', version='1')))
        self.send(dict(jsonrpc='2.0', method='notifications/initialized'))
        self.tool('load_media', file_path=str(rom))
        self.tool('debug_pause')
        areas = self.tool('list_memory_areas')['areas']
        self.ram = next(area['id'] for area in areas if area['name'] == 'RAM')
        self.rom2 = next(area['id'] for area in areas
                         if area['name'] == 'ROM2' and area['size'] == 16384)

    def read_responses(self):
        for line in self.p.stdout:
            self.responses.put(line)
        self.responses.put(b'')

    def call(self, method, params):
        self.i += 1
        self.send(dict(jsonrpc='2.0', id=self.i, method=method, params=params))
        line = self.responses.get(timeout=10)
        assert line, 'Gearsystem stopped'
        reply = json.loads(line)
        assert reply['id'] == self.i and 'error' not in reply, reply
        return reply['result']

    def tool(self, tool_name, **args):
        result = self.call('tools/call', dict(name=tool_name, arguments=args))
        assert not result.get('isError'), result
        return json.loads(result['content'][0]['text'])

    def run_to_break(self, frames):
        self.call('tools/call', dict(name='debug_step_frame',
                                    arguments=dict(frames=frames, mode='sync')))
        # Some Windows hosts report the async completion one poll late.
        for _ in range(100):
            status = self.tool('debug_get_status')
            if status['paused']:
                return status['pc'].upper()
            time.sleep(0.01)
        raise AssertionError(('frame request did not stop', status))


REFRESH_ADDRESSES = ('88A7', '88E2', '88F1', '890B', '8921', 'ABF7', 'B07C',
                     'B124', 'B250', 'B526', 'B804', '8A58', '95A9', 'BC21')


def capture(game, zone, ticks, fixed_refresh, title_phase, checkpoint=None):
    game.tool('set_breakpoint', address='B7A9')
    assert game.run_to_break(600) == 'B7A9'
    for _ in range(256):
        if game.read()[0x49] == title_phase:
            break
        game.tool('debug_step_into')
        assert game.run_to_break(2) == 'B7A9'
    else:
        raise AssertionError('title phase not reached')
    game.tool('remove_breakpoint', address='B7A9')
    game.tool('set_breakpoint', address='4414')
    game.button('press')
    game.step()
    game.button('release')
    assert game.run_to_break(400) == '4414'
    game.tool('write_memory', area=game.ram, offset='006B', bytes=f'{zone:02X}')
    game.tool('remove_breakpoint', address='4414')
    game.tool('set_breakpoint', address='1984')
    assert game.run_to_break(200) == '1984'
    if fixed_refresh:
        for address in REFRESH_ADDRESSES:
            game.tool('set_breakpoint', address=address)

    trace = bytearray()
    flags = []
    rng = []
    seed = 17
    previous = 0
    for tick in range(1, ticks + 1):
        held = 4 if 400 <= tick % 600 < 500 else 8
        if tick % 12 < 4:
            held |= 16
        if tick % 35 < 4:
            held |= 32
        game.tool('write_memory', area=game.ram, offset='012F',
                  bytes=f'{held:02X} {held & ~previous:02X}')
        previous = held
        ram = bytes.fromhex(game.tool('read_memory', area=game.ram,
                                      offset='0000', size=0xd40)['data'])
        trace.extend(ram[0x49:0x4a] + ram[0x6b:0x6c] + ram[0x12f:0x131] + ram[0x300:0x780])
        flags.append((tick, *(ram[address] for address in (0x49, 0x141, 0x143, 0xd3a, 0xa20, 0x800))))
        if checkpoint is not None and tick % 100 == 0:
            checkpoint(trace, flags, rng)
        if tick == ticks:
            break
        game.tool('debug_step_into')
        for _ in range(100):
            pc = game.run_to_break(4)
            if pc == '1984':
                break
            assert fixed_refresh and pc in REFRESH_ADDRESSES, (tick, pc)
            opcode = bytes.fromhex(game.tool('read_memory', area=game.rom2,
                                             offset=f'{int(pc, 16)-0x8000:04X}', size=2)['data'])
            if opcode == b'\xed\x5f':
                seed = (109 * seed + 89) & 255
                game.tool('write_z80_register', name='R', value=f'{seed:02X}')
                rng.append((tick, pc, seed))
            game.tool('debug_step_into')
        else:
            raise AssertionError(('logical tick not reached', tick))
    return trace, flags, rng


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('sms', type=Path)
    parser.add_argument('zone', type=int, choices=range(2, 22))
    parser.add_argument('ticks', type=int)
    parser.add_argument('prefix', type=Path)
    parser.add_argument('--rng-fixture', action='store_true')
    parser.add_argument('--title-phase', type=int, choices=range(256), default=90)
    args = parser.parse_args()
    assert args.ticks > 0
    assert hashlib.sha256(args.sms.read_bytes()).hexdigest() == '19b2d692a9a57aac3ab465a352c5e7d7f4b0f08a7ffaa27cc716c644876c58fb'
    def write_capture(trace, flags, rng):
        args.prefix.with_suffix('.trace').write_bytes(trace)
        args.prefix.with_suffix('.flags').write_text('\n'.join(' '.join(map(str, row)) for row in flags) + '\n')
        args.prefix.with_suffix('.rng').write_text('\n'.join(' '.join(map(str, row)) for row in rng) + '\n')

    with tempfile.TemporaryDirectory() as work:
        game = SourceGear(work, args.sms.resolve())
        try:
            trace, flags, rng = capture(game, args.zone, args.ticks, args.rng_fixture, args.title_phase, write_capture)
        finally:
            game.close()
    write_capture(trace, flags, rng)
    deltas = sorted({(b[2] - a[2]) % 256 for a, b in zip(flags, flags[1:])})
    print('zone', args.zone, 'ticks', len(flags), 'first phase', trace[0],
          'IRQ deltas', deltas, 'CD3A/CA20/C800 busy ticks',
          [sum(row[index] != 0 for row in flags) for index in (4, 5, 6)])


if __name__ == '__main__':
    main()
