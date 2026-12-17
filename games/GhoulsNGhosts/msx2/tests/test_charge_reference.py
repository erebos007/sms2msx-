"""Original SMS charge reference, using Gearsystem 3.9.25 MCP.
Usage: test_charge_reference.py original.sms > trace.txt
Only the spell selector at C045 is injected. Title, hold and release are
controller events. Samples are at emulated frame boundaries, not Z80 ticks.
"""
import hashlib
import json
import os
from pathlib import Path
import select
import subprocess
import sys
import tempfile


class Gear:
    def __init__(self, work, rom):
        self.p = subprocess.Popen(['gearsystem', '--headless', '--mcp-stdio'],
            stdin=subprocess.PIPE, stdout=subprocess.PIPE,
            env=dict(os.environ, HOME=work, XDG_CONFIG_HOME=work,
                     XDG_DATA_HOME=work, XDG_CACHE_HOME=work, SDL_AUDIODRIVER='dummy'))
        self.i = 0
        self.call('initialize', dict(protocolVersion='2025-11-25', capabilities={},
                                    clientInfo=dict(name='gng-charge', version='1')))
        self.send(dict(jsonrpc='2.0', method='notifications/initialized'))
        self.tool('load_media', file_path=str(rom))
        self.tool('debug_pause')
        self.ram = next(a['id'] for a in self.tool('list_memory_areas')['areas'] if a['name']=='RAM')

    def send(self, message):
        self.p.stdin.write((json.dumps(message)+'\n').encode())
        self.p.stdin.flush()

    def call(self, method, params):
        self.i += 1
        self.send(dict(jsonrpc='2.0', id=self.i, method=method, params=params))
        assert select.select([self.p.stdout], [], [], 10)[0], method
        reply = json.loads(self.p.stdout.readline())
        assert reply['id'] == self.i and 'error' not in reply, reply
        return reply['result']

    def tool(self, name, **args):
        result = self.call('tools/call', dict(name=name, arguments=args))
        assert not result.get('isError'), result
        return json.loads(result['content'][0]['text'])

    def step(self, n=1):
        assert self.tool('debug_step_frame', frames=n, mode='sync')['frames_executed'] == n

    def read(self):
        return bytes.fromhex(self.tool('read_memory', area=self.ram, offset='0000', size=0x350)['data'])

    def button(self, action):
        self.tool('controller_button', player=1, button='1', action=action)

    def close(self):
        self.p.terminate()
        self.p.wait(timeout=5)


def main(rom):
    assert hashlib.sha256(rom.read_bytes()).hexdigest() == '19b2d692a9a57aac3ab465a352c5e7d7f4b0f08a7ffaa27cc716c644876c58fb'
    with tempfile.TemporaryDirectory() as work:
        g = Gear(work, rom)
        try:
            g.step(360); g.button('press'); g.step(); g.button('release'); g.step(280)
            for i in range(150):
                a = g.read()
                if a[0x302] and a[0x31] == 0:
                    break
                g.step()
            else:
                raise AssertionError('game not reached')
            g.step(8)
            g.tool('write_memory', area=g.ram, offset='0045', bytes='00')
            g.button('press')
            pulses = set()
            released = False
            for i in range(125):
                if i == 86:
                    g.button('release')
                g.step(); a = g.read()
                print(i+1, a[0x48], a[0x316], a[0x317], a[0x31],
                      a[0x2d0:0x2e0].hex(), a[0x200:0x260].hex())
                if a[0x48] >= 63 and a[0x31] == 0:
                    pulses.add(tuple(a[0x2d6:0x2d8]))
                if i >= 86 and a[0x31] == 1 and a[0x317] == 75:
                    released = True
            assert pulses == {(0x36,0x3a),(0x3f,0x3f)} and released, (pulses,released)
            print('PASS: CRAM6/7 alternate 36/3A and 3F/3F; release selects pose 75')
        finally:
            g.close()


if __name__ == '__main__':
    main(Path(sys.argv[1]).resolve())
