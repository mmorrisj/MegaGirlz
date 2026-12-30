"""Turn the game's songs into MIDI files for a music program, and back.

    python tools/song_midi.py export [climb hush ...] [--out midi]
    python tools/song_midi.py import midi/climb.mid [--check]

Import writes only what changed: the notes and the speed. Volumes and the sound
of each part stay as they are in assets/audio/music/. A song allows one note
at a time per part, starting on a 16th; anything else is rounded and reported.
"""

from __future__ import annotations

import argparse
import re
import struct
import sys
from collections import Counter
from dataclasses import dataclass, field
from pathlib import Path

MUSIC_DIR = Path(__file__).resolve().parent.parent / "assets" / "audio" / "music"
TICKS_PER_BEAT = 480
STEPS_PER_BEAT = 4
STEPS_PER_BAR = 16
DRUM_CHANNEL = 9

SEMITONES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
SHARPS = "C C# D D# E F F# G G# A A# B".split()

# Our drums are pitched noise; these are the General MIDI drums they sound like.
DRUMS = {
    ("kick", "C2"): 36,
    ("snare", "C6"): 38,
    ("snare", "A5"): 40,
    ("hats", "C8"): 42,
    ("crash", "A6"): 49,
}
# General MIDI instruments, only so it sounds about right in a music program.
PROGRAMS = {"lead": 80, "second": 80, "arp": 80, "tune": 80, "brass": 62, "bass": 38, "bell": 14, "drum": 117, "boom": 118}

CHANNEL_PATTERN = re.compile(
    r'(?P<head>\[sub_resource type="Resource" id="ChiptuneChannel_(?P<name>\w+)"\].*?\nnotes = ")(?P<notes>[^"]*)"(?P<rest>.*?)(?=\n\[)',
    re.S,
)


class SongError(ValueError):
    """A file that can't be converted, in words for the person running this."""


@dataclass
class Note:
    pitch: int
    start: int
    length: int


@dataclass
class Track:
    name: str = ""
    # (channel, pitch, start tick, end tick)
    notes: list[tuple[int, int, int, int]] = field(default_factory=list)


def to_midi(name: str) -> int:
    accidental = name[1:-1]
    return 12 * (int(name[-1]) + 1) + SEMITONES[name[0]] + accidental.count("#") - accidental.count("b")


def to_name(pitch: int) -> str:
    return f"{SHARPS[pitch % 12]}{pitch // 12 - 1}"


def read_parts(text: str) -> dict[str, list[str]]:
    """Each part's name and its steps: a note, "-" to hold it or "." to rest."""
    parts = {m["name"]: m["notes"].replace("\\n", " ").split() for m in CHANNEL_PATTERN.finditer(text)}
    if not parts:
        raise SongError("This is not one of the game's songs.")
    return parts


def read_bpm(text: str) -> float:
    return float(re.search(r"^bpm = (\S+)", text, re.M)[1])


def tokens_to_notes(tokens: list[str]) -> list[tuple[str, int, int]]:
    notes: list[tuple[str, int, int]] = []
    held = False
    for step, token in enumerate(tokens):
        if token == "-" and held:
            name, start, length = notes[-1]
            notes[-1] = (name, start, length + 1)
        elif token not in "-.":
            notes.append((token, step, 1))
            held = True
        else:
            held = False
    return notes


# --- Writing MIDI ---------------------------------------------------------


def _varlen(value: int) -> bytes:
    out = [value & 0x7F]
    while value := value >> 7:
        out.append((value & 0x7F) | 0x80)
    return bytes(reversed(out))


def _chunk(events: list[tuple[int, int, bytes]]) -> bytes:
    data, now = b"", 0
    for tick, _, message in sorted(events, key=lambda event: event[:2]):
        data += _varlen(tick - now) + message
        now = tick
    data += b"\x00\xff\x2f\x00"
    return b"MTrk" + struct.pack(">I", len(data)) + data


def _name_event(name: str) -> tuple[int, int, bytes]:
    return 0, 0, b"\xff\x03" + _varlen(len(name)) + name.encode()


def song_to_midi(text: str, title: str) -> bytes:
    parts = read_parts(text)
    volumes = {m["name"]: float(re.search(r"^volume = (\S+)", m["rest"], re.M)[1]) for m in CHANNEL_PATTERN.finditer(text)}
    loudest = max(volumes.values())
    step_ticks = TICKS_PER_BEAT // STEPS_PER_BEAT
    tempo = round(60_000_000 / read_bpm(text))
    chunks = [_chunk([_name_event(title), (0, 1, b"\xff\x51\x03" + tempo.to_bytes(3, "big")), (0, 1, b"\xff\x58\x04\x04\x02\x18\x08")])]
    next_channel = 0
    for name, tokens in parts.items():
        is_drum = any(key[0] == name for key in DRUMS)
        channel = DRUM_CHANNEL if is_drum else next_channel
        next_channel += not is_drum
        # Ears hear loudness on a curve, and so do MIDI players.
        level = max(20, round(120 * (volumes[name] / loudest) ** 0.5))
        events = [_name_event(name)]
        if not is_drum:
            events += [(0, 1, bytes([0xC0 | channel, PROGRAMS.get(name, 80)])), (0, 1, bytes([0xB0 | channel, 7, level]))]
        for token, start, length in tokens_to_notes(tokens):
            pitch = DRUMS[name, token] if is_drum else to_midi(token)
            velocity = level if is_drum else 100
            # A note ends before the next begins at the same tick.
            events.append((start * step_ticks, 3, bytes([0x90 | channel, pitch, velocity])))
            events.append(((start + length) * step_ticks, 2, bytes([0x80 | channel, pitch, 0])))
        chunks.append(_chunk(events))
    return b"MThd" + struct.pack(">IHHH", 6, 1, len(chunks), TICKS_PER_BEAT) + b"".join(chunks)


# --- Reading MIDI ---------------------------------------------------------


def read_midi(data: bytes) -> tuple[int, float | None, list[Track]]:
    """Ticks per beat, the speed, and the tracks with their notes."""
    if data[:4] != b"MThd":
        raise SongError("This is not a MIDI file. (An MP3 can't be turned back into notes.)")
    header_size, _, _, division = struct.unpack(">IHHH", data[4:14])
    if division & 0x8000:
        raise SongError("This MIDI file counts in film frames; export it with beats instead.")
    tracks: list[Track] = []
    bpm: float | None = None
    at = 8 + header_size
    while at + 8 <= len(data):
        kind, size = data[at : at + 4], struct.unpack(">I", data[at + 4 : at + 8])[0]
        if kind == b"MTrk":
            track, speed = _read_track(data[at + 8 : at + 8 + size])
            tracks.append(track)
            bpm = bpm or speed
        at += 8 + size
    return division, bpm, tracks


def _read_track(data: bytes) -> tuple[Track, float | None]:
    track, bpm = Track(), None
    at = tick = status = 0
    sounding: dict[tuple[int, int], int] = {}

    def varlen() -> int:
        nonlocal at
        value = 0
        while True:
            byte = data[at]
            at += 1
            value = value << 7 | byte & 0x7F
            if byte < 0x80:
                return value

    def stop(channel: int, pitch: int) -> None:
        if (channel, pitch) in sounding:
            track.notes.append((channel, pitch, sounding.pop((channel, pitch)), tick))

    while at < len(data):
        tick += varlen()
        if data[at] == 0xFF:
            kind = data[at + 1]
            at += 2
            size = varlen()
            body = data[at : at + size]
            at += size
            if kind == 0x03 and not track.name:
                track.name = body.decode("utf-8", "replace").strip()
            elif kind == 0x51 and bpm is None:
                bpm = 60_000_000 / int.from_bytes(body, "big")
            continue
        if data[at] in (0xF0, 0xF7):
            at += 1
            size = varlen()
            at += size
            continue
        if data[at] >= 0x80:
            status = data[at]
            at += 1
        kind, channel = status & 0xF0, status & 0x0F
        if kind in (0xC0, 0xD0):
            at += 1
            continue
        first, second = data[at], data[at + 1]
        at += 2
        if kind == 0x90 and second > 0:
            stop(channel, first)
            sounding[channel, first] = tick
        elif kind in (0x80, 0x90):
            stop(channel, first)
    for channel, pitch in list(sounding):
        stop(channel, pitch)
    return track, bpm


# --- Back into a song -----------------------------------------------------


def _sort_into_parts(tracks: list[Track], parts: dict[str, list[str]], warnings: list[str]) -> dict[str, list[tuple[int, int, int]]]:
    """Notes by part: by track name, else by the MIDI channel export gave it."""
    melodic = [name for name in parts if not any(key[0] == name for key in DRUMS)]
    found: dict[str, list[tuple[int, int, int]]] = {name: [] for name in parts}
    strangers: Counter[str] = Counter()
    for track in tracks:
        for channel, pitch, start, end in track.notes:
            drum = next((key[0] for key, value in DRUMS.items() if value == pitch and key[0] in parts), None)
            name = track.name.lower()
            if channel == DRUM_CHANNEL or name in parts and name not in melodic:
                part = drum
            elif name in parts:
                part = name
            else:
                part = melodic[channel] if channel < len(melodic) else None
            if part:
                found[part].append((pitch, start, end))
            else:
                strangers[f"track '{track.name}', note {pitch}"] += 1
    for what, count in strangers.items():
        warnings.append(f"{count} notes fit no part of this song and were left out ({what}).")
    return found


def _fit_to_steps(name: str, raw: list[tuple[int, int, int]], step_ticks: float, warnings: list[str]) -> list[Note]:
    """One note at a time, each on a step. The highest wins, as a tune would."""
    by_step: dict[int, Note] = {}
    moved = dropped = 0
    for pitch, start, end in raw:
        step = round(start / step_ticks)
        moved += abs(start / step_ticks - step) > 0.1
        note = Note(pitch, step, max(round(end / step_ticks) - step, 1))
        if step in by_step:
            dropped += 1
            if by_step[step].pitch >= pitch:
                continue
        by_step[step] = note
    notes = [by_step[step] for step in sorted(by_step)]
    for note, following in zip(notes, notes[1:]):
        note.length = min(note.length, following.start - note.start)
    if moved:
        warnings.append(f"{name}: {moved} notes were between steps and moved to the nearest 16th.")
    if dropped:
        warnings.append(f"{name}: {dropped} notes were left out, because a part plays one note at a time.")
    return notes


def _write_part(name: str, old: list[str], notes: list[Note], steps: int) -> list[str]:
    """The part's steps, spelled as before wherever nothing changed."""
    is_drum = any(key[0] == name for key in DRUMS)
    before = {start: (token, length) for token, start, length in tokens_to_notes(old)}
    spelling: dict[int, str] = {}
    lengths: dict[str, Counter[int]] = {}
    for token, length in before.values():
        spelling.setdefault(to_midi(token), token)
        lengths.setdefault(token, Counter())[length] += 1
    new = ["."] * steps
    for index, note in enumerate(notes):
        if is_drum:
            token = next(key[1] for key, value in DRUMS.items() if key[0] == name and value == note.pitch)
            # Music programs shorten drum hits; the length is part of our sound.
            length = before[note.start][1] if before.get(note.start, ("",))[0] == token else (lengths[token].most_common(1)[0][0] if token in lengths else 1)
            limit = notes[index + 1].start if index + 1 < len(notes) else steps
            length = min(length, limit - note.start)
        else:
            was = before.get(note.start, ("", 0))[0]
            token = was if was and to_midi(was) == note.pitch else spelling.get(note.pitch, to_name(note.pitch))
            length = note.length
        new[note.start : note.start + length] = [token] + ["-"] * (length - 1)
    held = False
    for step, token in enumerate(new):
        # A hold after a rest is silent too: leave it the way it was written.
        if token == "." and not held and step < len(old) and old[step] == "-":
            new[step] = "-"
        held = token != "." and (token != "-" or held)
    return new


def midi_to_song(text: str, data: bytes) -> tuple[str, list[str], list[str]]:
    """The song with the MIDI file's notes, what changed, and any warnings."""
    division, bpm, tracks = read_midi(data)
    parts = read_parts(text)
    warnings: list[str] = []
    changes: list[str] = []
    step_ticks = division / STEPS_PER_BEAT
    found = _sort_into_parts(tracks, parts, warnings)
    fitted = {name: _fit_to_steps(name, raw, step_ticks, warnings) for name, raw in found.items()}
    if not any(fitted.values()):
        raise SongError("No notes were found for this song. Is it the right MIDI file?")
    old_steps = max(len(tokens) for tokens in parts.values())
    # A new note may make the song longer, by whole bars. It never gets shorter.
    last_start = max(notes[-1].start for notes in fitted.values() if notes)
    steps = old_steps if last_start < old_steps else (last_start // STEPS_PER_BAR + 1) * STEPS_PER_BAR
    if steps != old_steps:
        changes.append(f"length: {old_steps // STEPS_PER_BAR} to {steps // STEPS_PER_BAR} bars")
    for name, notes in fitted.items():
        for note in notes:
            note.length = min(note.length, steps - note.start)
        if parts[name] and not notes and tokens_to_notes(parts[name]):
            warnings.append(f"{name}: this part is now silent. Was its track renamed or left out?")

    def replace(match: re.Match[str]) -> str:
        name = match["name"]
        new = _write_part(name, parts[name], fitted[name], steps)
        if new == parts[name]:
            return match[0]
        count = sum(a != b for a, b in zip(new, parts[name])) + abs(len(new) - len(parts[name]))
        bars = sorted({step // STEPS_PER_BAR + 1 for step in range(steps) if step >= len(parts[name]) or new[step] != parts[name][step]})
        changes.append(f"{name}: {count} steps, in bars {', '.join(map(str, bars))}")
        lines = [" ".join(new[at : at + STEPS_PER_BAR]) for at in range(0, steps, STEPS_PER_BAR)]
        separator = "\\n" if "\\n" in match["notes"] else "\n"
        return f'{match["head"]}{separator.join(lines)}"{match["rest"]}'

    result = CHANNEL_PATTERN.sub(replace, text)
    old_bpm = read_bpm(text)
    if bpm and abs(bpm - old_bpm) > 0.01:
        changes.append(f"speed: {old_bpm:g} to {bpm:.2f} beats a minute")
        result = re.sub(r"^bpm = \S+", f"bpm = {float(round(bpm, 2))}", result, count=1, flags=re.M)
    return result, changes, warnings


# --- Command line ---------------------------------------------------------


def main(arguments: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    commands = parser.add_subparsers(dest="command", required=True)
    export = commands.add_parser("export", help="write songs as MIDI files")
    export.add_argument("songs", nargs="*", help="for example: climb hush (default: all)")
    export.add_argument("--out", type=Path, default=Path("midi"))
    bring = commands.add_parser("import", help="bring an edited MIDI file back into its song")
    bring.add_argument("midi", type=Path)
    bring.add_argument("--song", help="which song it is, if the file was renamed")
    bring.add_argument("--check", action="store_true", help="only say what would change")
    options = parser.parse_args(arguments)
    try:
        if options.command == "export":
            options.out.mkdir(parents=True, exist_ok=True)
            for name in options.songs or sorted(path.stem for path in MUSIC_DIR.glob("*.tres")):
                path = options.out / f"{name}.mid"
                path.write_bytes(song_to_midi(_song_path(name).read_text(encoding="utf-8"), name))
                print(f"Wrote {path}")
            return 0
        path = _song_path(options.song or options.midi.stem)
        if not options.midi.is_file():
            raise SongError(f"There is no file {options.midi}.")
        result, changes, warnings = midi_to_song(path.read_bytes().decode("utf-8"), options.midi.read_bytes())
    except (SongError, IndexError, struct.error) as error:
        print(f"Error: {error if isinstance(error, SongError) else 'the MIDI file is damaged or cut short.'}", file=sys.stderr)
        return 1
    for warning in warnings:
        print(f"Note: {warning}")
    print("\n".join(changes) if changes else "Nothing changed.")
    if changes and not options.check:
        path.write_bytes(result.encode("utf-8"))
        print(f"Saved {path.name}")
    return 0


def _song_path(name: str) -> Path:
    path = MUSIC_DIR / f"{name}.tres"
    if not path.is_file():
        raise SongError(f"There is no song called '{name}'. There are: {', '.join(sorted(p.stem for p in MUSIC_DIR.glob('*.tres')))}.")
    return path


if __name__ == "__main__":
    sys.exit(main())
