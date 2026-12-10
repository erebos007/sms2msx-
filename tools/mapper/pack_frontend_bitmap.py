"""Pack SCREEN 5 bitmap data for sequential VRAM upload."""

def encode(data):
    """Emit 1?127 literal bytes or a repeated byte, terminated by zero."""
    result = bytearray()
    position = 0

    def repetitions(start):
        end = start + 1
        while end < min(start + 127, len(data)) and data[end] == data[start]:
            end += 1
        return end - start

    while position < len(data):
        count = repetitions(position)
        if count >= 3:
            result.extend((128 | count, data[position]))
            position += count
            continue
        start = position
        position += 1
        while position < min(start + 127, len(data)) and repetitions(position) < 3:
            position += 1
        result.append(position - start)
        result.extend(data[start:position])
    result.append(0)
    return bytes(result)
