"""Install the pair worker at the verified painter entry points."""


def patch_painter(painter, pair_entry, erase_entry):
    result = bytearray(painter)
    for address, target in ((0xa5b3, pair_entry), (0xa469, erase_entry)):
        offset = address - 0xa400
        assert result[offset:offset+3] == b'\x3a\x90\xe7'
        result[offset:offset+3] = b'\xc3' + target.to_bytes(2, 'little')
    return result
