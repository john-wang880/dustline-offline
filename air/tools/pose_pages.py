"""Lossless 38-bone pose references shared by the first-person weapons.

Keep the 20 view/aim floats and all rigid part matrices local to the take.
Only byte-identical palettes share an index, including signs of zero.
"""
import struct

VIEW = 20*4
PALETTE = 38*12*4
PAGE = 128


class PoseTable:
    def __init__(self):
        self.ids = {}
        self.count = 0

    def encode(self, item, raw):
        stride = VIEW+PALETTE+len(item["sections"])*48
        size = item["frames"]*stride
        if len(raw) <= size:
            raise ValueError("missing meshes")
        result = bytearray()
        for pos in range(0, size, stride):
            start = pos+VIEW
            end = start+PALETTE
            data = raw[start:end]
            index = self.ids.setdefault(data, len(self.ids))
            if index > 65535:
                raise ValueError("pose table exceeds 16-bit index")
            result.extend(raw[pos:start])
            result.extend(struct.pack("<H", index))
            result.extend(raw[end:pos+stride])
            self.count += 1
        result.extend(raw[size:])
        return bytes(result)

    def blocks(self):
        rows = list(self.ids)
        for start in range(0, len(rows), PAGE):
            yield b"".join(rows[start:start+PAGE])


def restore(item, data, pages):
    """Return the original interleaved buffers for offline QA or an old kit."""
    if not pages:
        return data
    stride = VIEW+2+len(item["sections"])*48
    frames = item["frames"]*stride
    if len(data) <= frames:
        raise ValueError("truncated take")
    result = bytearray()
    for pos in range(0, frames, stride):
        ref = pos+VIEW
        code = struct.unpack_from("<H", data, ref)[0]
        i, slot = divmod(code, PAGE)
        if i >= len(pages) or (slot+1)*PALETTE > len(pages[i]):
            raise ValueError("missing pose")
        result.extend(data[pos:ref])
        result.extend(pages[i][slot*PALETTE:(slot+1)*PALETTE])
        result.extend(data[ref+2:pos+stride])
    result.extend(data[frames:])
    return bytes(result)
