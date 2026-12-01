"""Minimal reader and writer for Aseprite (.aseprite) files.

Covers what the sprite pipeline needs: RGBA sprites, normal and group layers,
raw/linked/compressed cels, and animation tags. Anything else (indexed color,
tilemaps, blend modes, partial opacity) raises AsepriteError instead of being
silently exported wrong.

Format reference: https://github.com/aseprite/aseprite/blob/main/docs/ase-file-specs.md
"""

from __future__ import annotations

import struct
import zlib
from dataclasses import dataclass, field
from pathlib import Path

HEADER_MAGIC = 0xA5E0
FRAME_MAGIC = 0xF1FA
HEADER_SIZE = 128

CHUNK_LAYER = 0x2004
CHUNK_CEL = 0x2005
CHUNK_COLOR_PROFILE = 0x2007
CHUNK_TAGS = 0x2018
CHUNK_PALETTE = 0x2019

LAYER_NORMAL = 0
LAYER_GROUP = 1

CEL_RAW = 0
CEL_LINKED = 1
CEL_COMPRESSED = 2

HEADER_FLAG_LAYER_OPACITY = 1
HEADER_FLAG_LAYER_UUID = 4

Pixel = tuple[int, int, int, int]
TRANSPARENT: Pixel = (0, 0, 0, 0)


class AsepriteError(Exception):
    """The file is malformed or uses a feature this pipeline does not support."""


@dataclass
class Image:
    """A width x height RGBA image stored row by row."""

    width: int
    height: int
    pixels: list[Pixel]

    @classmethod
    def blank(cls, width: int, height: int) -> Image:
        return cls(width, height, [TRANSPARENT] * (width * height))

    def get(self, x: int, y: int) -> Pixel:
        return self.pixels[y * self.width + x]

    def set(self, x: int, y: int, pixel: Pixel) -> None:
        self.pixels[y * self.width + x] = pixel


@dataclass
class Layer:
    name: str
    kind: int = LAYER_NORMAL
    child_level: int = 0
    blend_mode: int = 0
    opacity: int = 255
    visible: bool = True


@dataclass
class Cel:
    """Pixels of one layer in one frame, placed at (x, y) on the canvas."""

    x: int
    y: int
    image: Image


@dataclass
class Tag:
    name: str
    from_frame: int
    to_frame: int


@dataclass
class Sprite:
    width: int
    height: int
    layers: list[Layer]
    tags: list[Tag]
    durations_ms: list[int]
    # cels[frame][layer_index]; a missing key means the layer is empty there.
    cels: list[dict[int, Cel]] = field(default_factory=list)

    @property
    def frame_count(self) -> int:
        return len(self.durations_ms)

    def layer_index(self, name: str) -> int:
        matches = [i for i, layer in enumerate(self.layers) if layer.name == name]
        if not matches:
            raise AsepriteError(f"no layer named {name!r}")
        if len(matches) > 1:
            raise AsepriteError(f"more than one layer named {name!r}")
        return matches[0]

    def leaf_layers(self, name: str) -> list[int]:
        """The named layer, or every normal layer inside it if it is a group."""
        index = self.layer_index(name)
        if self.layers[index].kind != LAYER_GROUP:
            return [index]
        level = self.layers[index].child_level
        # A group's children follow it in the file, one child level deeper.
        leaves: list[int] = []
        for i in range(index + 1, len(self.layers)):
            if self.layers[i].child_level <= level:
                break
            if self.layers[i].kind == LAYER_NORMAL:
                leaves.append(i)
        return leaves

    def tag(self, name: str) -> Tag:
        for tag in self.tags:
            if tag.name == name:
                return tag
        raise AsepriteError(f"no tag named {name!r}")

    def composite(self, frame: int, layer_names: list[str]) -> Image:
        """Draws the given layers of one frame, bottom to top in file order.

        Pixels are fully opaque or fully transparent (pixel art), so a
        layer's opaque pixels simply replace whatever is below them.
        """
        indices = sorted({i for name in layer_names for i in self.leaf_layers(name)})
        out = Image.blank(self.width, self.height)
        for index in indices:
            cel = self.cels[frame].get(index)
            if cel is None:
                continue
            for cy in range(cel.image.height):
                y = cel.y + cy
                if not 0 <= y < self.height:
                    continue
                for cx in range(cel.image.width):
                    x = cel.x + cx
                    pixel = cel.image.get(cx, cy)
                    if pixel[3] and 0 <= x < self.width:
                        out.set(x, y, pixel)
        return out


class _Reader:
    def __init__(self, data: bytes, offset: int = 0) -> None:
        self.data = data
        self.pos = offset

    def unpack(self, fmt: str) -> tuple:
        values = struct.unpack_from("<" + fmt, self.data, self.pos)
        self.pos += struct.calcsize("<" + fmt)
        return values

    def string(self) -> str:
        (length,) = self.unpack("H")
        text = self.data[self.pos : self.pos + length].decode("utf-8")
        self.pos += length
        return text


def _decode_pixels(raw: bytes, width: int, height: int, where: str) -> Image:
    if len(raw) != width * height * 4:
        raise AsepriteError(f"{where}: pixel data has the wrong size")
    pixels: list[Pixel] = []
    for i in range(0, len(raw), 4):
        r, g, b, a = raw[i : i + 4]
        if a not in (0, 255):
            raise AsepriteError(
                f"{where}: pixel with alpha {a}; pixel art must be fully opaque or transparent"
            )
        pixels.append(TRANSPARENT if a == 0 else (r, g, b, a))
    return Image(width, height, pixels)


def read(path: Path) -> Sprite:
    data = path.read_bytes()
    reader = _Reader(data)
    _size, magic, frames, width, height, depth, flags = reader.unpack("IHHHHHI")
    if magic != HEADER_MAGIC:
        raise AsepriteError(f"{path}: not an Aseprite file")
    if depth != 32:
        raise AsepriteError(
            f"{path}: color depth {depth}; use Sprite > Color Mode > RGB Color"
        )

    sprite = Sprite(width, height, layers=[], tags=[], durations_ms=[])
    offset = HEADER_SIZE
    for frame in range(frames):
        frame_reader = _Reader(data, offset)
        frame_size, frame_magic, old_chunks, duration, _, new_chunks = (
            frame_reader.unpack("IHHH2sI")
        )
        if frame_magic != FRAME_MAGIC:
            raise AsepriteError(f"{path}: bad frame header at frame {frame}")
        sprite.durations_ms.append(duration)
        sprite.cels.append({})
        chunk_count = new_chunks or old_chunks
        chunk_pos = offset + 16
        for _ in range(chunk_count):
            chunk_size, chunk_type = struct.unpack_from("<IH", data, chunk_pos)
            body = _Reader(data[: chunk_pos + chunk_size], chunk_pos + 6)
            if chunk_type == CHUNK_LAYER:
                _read_layer(body, sprite, flags, path)
            elif chunk_type == CHUNK_CEL:
                _read_cel(body, sprite, frame, path)
            elif chunk_type == CHUNK_TAGS:
                _read_tags(body, sprite)
            chunk_pos += chunk_size
        offset += frame_size
    return sprite


def _read_layer(body: _Reader, sprite: Sprite, header_flags: int, path: Path) -> None:
    flags, kind, level, _, _, blend, opacity, _ = body.unpack("HHHHHHB3s")
    name = body.string()
    if not header_flags & HEADER_FLAG_LAYER_OPACITY:
        opacity = 255
    if kind not in (LAYER_NORMAL, LAYER_GROUP):
        raise AsepriteError(
            f"{path}: layer {name!r} is a tilemap layer, which is not supported"
        )
    sprite.layers.append(Layer(name, kind, level, blend, opacity, bool(flags & 1)))


def _read_cel(body: _Reader, sprite: Sprite, frame: int, path: Path) -> None:
    layer_index, x, y, opacity, cel_type, z_index, _ = body.unpack("HhhBHh5s")
    layer = sprite.layers[layer_index]
    where = f"{path}: layer {layer.name!r}, frame {frame + 1}"
    if layer.blend_mode != 0 or layer.opacity != 255 or opacity != 255:
        raise AsepriteError(
            f"{where}: only Normal blend mode at 100% opacity is supported"
        )
    if z_index != 0:
        raise AsepriteError(f"{where}: cel z-index is not supported")
    if cel_type == CEL_LINKED:
        (source_frame,) = body.unpack("H")
        sprite.cels[frame][layer_index] = sprite.cels[source_frame][layer_index]
        return
    w, h = body.unpack("HH")
    raw = body.data[body.pos :]
    if cel_type == CEL_COMPRESSED:
        raw = zlib.decompress(raw)
    elif cel_type != CEL_RAW:
        raise AsepriteError(f"{where}: cel type {cel_type} is not supported")
    sprite.cels[frame][layer_index] = Cel(
        x, y, _decode_pixels(raw[: w * h * 4], w, h, where)
    )


def _read_tags(body: _Reader, sprite: Sprite) -> None:
    count, _ = body.unpack("H8s")
    for _ in range(count):
        from_frame, to_frame, _, _, _, _, _ = body.unpack("HHBH6s3sB")
        sprite.tags.append(Tag(body.string(), from_frame, to_frame))


def _chunk(chunk_type: int, payload: bytes) -> bytes:
    return struct.pack("<IH", len(payload) + 6, chunk_type) + payload


def _string(text: str) -> bytes:
    encoded = text.encode("utf-8")
    return struct.pack("<H", len(encoded)) + encoded


def _cropped(image: Image) -> tuple[int, int, Image] | None:
    """Trims transparent borders; returns (x, y, image) or None if empty."""
    xs = [i % image.width for i, p in enumerate(image.pixels) if p[3]]
    ys = [i // image.width for i, p in enumerate(image.pixels) if p[3]]
    if not xs:
        return None
    x0, x1, y0, y1 = min(xs), max(xs), min(ys), max(ys)
    crop = Image(
        x1 - x0 + 1,
        y1 - y0 + 1,
        [image.get(x, y) for y in range(y0, y1 + 1) for x in range(x0, x1 + 1)],
    )
    return x0, y0, crop


def write(path: Path, sprite: Sprite) -> None:
    """Writes an RGBA sprite with normal layers, compressed cels, and tags."""
    colors = sorted(
        {
            p
            for frame in sprite.cels
            for cel in frame.values()
            for p in cel.image.pixels
            if p[3]
        }
    )
    frames: list[bytes] = []
    for frame in range(sprite.frame_count):
        chunks: list[bytes] = []
        if frame == 0:
            # sRGB color profile, then the sprite's colors as its palette.
            chunks.append(
                _chunk(CHUNK_COLOR_PROFILE, struct.pack("<HHI8s", 1, 0, 0, b""))
            )
            palette = colors[:256] or [TRANSPARENT]
            entries = b"".join(struct.pack("<HBBBB", 0, *c) for c in palette)
            chunks.append(
                _chunk(
                    CHUNK_PALETTE,
                    struct.pack("<III8s", len(palette), 0, len(palette) - 1, b"")
                    + entries,
                )
            )
            for layer in sprite.layers:
                if layer.kind != LAYER_NORMAL:
                    raise AsepriteError("writing group layers is not supported")
                flags = (1 if layer.visible else 0) | 2  # visible, editable
                chunks.append(
                    _chunk(
                        CHUNK_LAYER,
                        struct.pack(
                            "<HHHHHHB3s", flags, LAYER_NORMAL, 0, 0, 0, 0, 255, b""
                        )
                        + _string(layer.name),
                    )
                )
            tags = b"".join(
                struct.pack(
                    "<HHBH6s3sB", t.from_frame, t.to_frame, 0, 0, b"", b"\0\0\0", 0
                )
                + _string(t.name)
                for t in sprite.tags
            )
            chunks.append(
                _chunk(CHUNK_TAGS, struct.pack("<H8s", len(sprite.tags), b"") + tags)
            )
        for layer_index, cel in sorted(sprite.cels[frame].items()):
            full = Image.blank(sprite.width, sprite.height)
            for cy in range(cel.image.height):
                for cx in range(cel.image.width):
                    pixel = cel.image.get(cx, cy)
                    if pixel[3]:
                        full.set(cel.x + cx, cel.y + cy, pixel)
            cropped = _cropped(full)
            if cropped is None:
                continue
            x, y, image = cropped
            raw = b"".join(bytes(p) for p in image.pixels)
            chunks.append(
                _chunk(
                    CHUNK_CEL,
                    struct.pack(
                        "<HhhBHh5sHH",
                        layer_index,
                        x,
                        y,
                        255,
                        CEL_COMPRESSED,
                        0,
                        b"",
                        image.width,
                        image.height,
                    )
                    + zlib.compress(raw, 9),
                )
            )
        body = b"".join(chunks)
        header = struct.pack(
            "<IHHH2sI",
            16 + len(body),
            FRAME_MAGIC,
            min(len(chunks), 0xFFFF),
            sprite.durations_ms[frame],
            b"",
            len(chunks),
        )
        frames.append(header + body)

    content = b"".join(frames)
    header = struct.pack(
        "<IHHHHHIHII4sHBBhhHH84s",
        HEADER_SIZE + len(content),
        HEADER_MAGIC,
        sprite.frame_count,
        sprite.width,
        sprite.height,
        32,
        HEADER_FLAG_LAYER_OPACITY,
        100,
        0,
        0,
        b"",
        len(colors[:256]) or 1,
        1,
        1,
        0,
        0,
        16,
        16,
        b"",
    )
    assert len(header) == HEADER_SIZE
    path.write_bytes(header + content)
