"""Songs to MIDI and back. Run: python -m unittest discover -s tools"""

import struct
import unittest

import song_midi
from song_midi import MUSIC_DIR, SongError, _chunk, midi_to_song, read_midi, read_parts, song_to_midi

CLIMB = (MUSIC_DIR / "climb.tres").read_text(encoding="utf-8")


def midi(tracks: dict[str, list[tuple[int, int, int, int]]], division: int = 96, bpm: float = 162.53) -> bytes:
    """A MIDI file as another program might write it. Notes: channel, pitch, start step, steps."""
    step = division // 4
    tempo = b"\xff\x51\x03" + round(60_000_000 / bpm).to_bytes(3, "big")
    chunks = [_chunk([(0, 1, tempo)])]
    for name, notes in tracks.items():
        events = [(0, 0, b"\xff\x03" + bytes([len(name)]) + name.encode())]
        for channel, pitch, start, steps in notes:
            events.append((int(start * step), 3, bytes([0x90 | channel, pitch, 90])))
            events.append((int((start + steps) * step), 2, bytes([0x90 | channel, pitch, 0])))  # Volume 0 also ends a note.
        chunks.append(_chunk(events))
    return b"MThd" + struct.pack(">IHHH", 6, 1, len(chunks), division) + b"".join(chunks)


def edited(change) -> bytes:
    """The climb re-exported by another program after `change` to its notes."""
    division, bpm, tracks = read_midi(song_to_midi(CLIMB, "climb"))
    step = division // 4
    notes = {t.name: [(c, p, a / step, (b - a) / step) for c, p, a, b in t.notes] for t in tracks if t.notes}
    change(notes)
    return midi(notes, bpm=bpm)


class SongMidiTest(unittest.TestCase):
    def test_every_song_comes_back_unchanged(self) -> None:
        for path in sorted(MUSIC_DIR.glob("*.tres")):
            with self.subTest(path.stem):
                text = path.read_text(encoding="utf-8")
                self.assertEqual(midi_to_song(text, song_to_midi(text, path.stem)), (text, [], []))

    def test_it_comes_back_from_another_program(self) -> None:
        self.assertEqual(midi_to_song(CLIMB, edited(lambda notes: None)), (CLIMB, [], []))

    def test_shortened_drums_keep_their_sound(self) -> None:
        def shorten(notes) -> None:
            for name in ("kick", "snare", "hats", "crash"):
                notes[name] = [(c, p, s, 0.1) for c, p, s, _ in notes[name]]

        self.assertEqual(midi_to_song(CLIMB, edited(shorten)), (CLIMB, [], []))

    def test_one_new_note_changes_only_that_note(self) -> None:
        def change(notes) -> None:
            channel, pitch, start, length = notes["lead"][0]
            notes["lead"][0] = (channel, pitch + 3, start, length)

        result, changes, warnings = midi_to_song(CLIMB, edited(change))
        old, new = read_parts(CLIMB), read_parts(result)
        self.assertEqual([(a, b) for a, b in zip(old["lead"], new["lead"]) if a != b], [("E4", "G4")])
        self.assertEqual({k: v for k, v in old.items() if k != "lead"}, {k: v for k, v in new.items() if k != "lead"})
        self.assertEqual((changes, warnings), (["lead: 1 steps, in bars 3"], []))
        self.assertEqual(sum(a != b for a, b in zip(CLIMB, result)), 1)

    def test_a_new_speed_is_kept(self) -> None:
        division, _, tracks = read_midi(song_to_midi(CLIMB, "climb"))
        notes = {t.name: [(c, p, a / 120, (b - a) / 120) for c, p, a, b in t.notes] for t in tracks if t.notes}
        result, changes, _ = midi_to_song(CLIMB, midi(notes, bpm=150))
        self.assertIn("\nbpm = 150.0\n", result)
        self.assertEqual(changes, ["speed: 162.53 to 150.00 beats a minute"])

    def test_what_a_part_cannot_play_is_reported(self) -> None:
        def change(notes) -> None:
            channel, pitch, start, length = notes["lead"][0]
            notes["lead"] += [(channel, pitch - 12, start, length), (channel, 60, 0.4, 1)]
            notes["other"] = [(12, 60, 0, 1)]

        _, _, warnings = midi_to_song(CLIMB, edited(change))
        self.assertEqual(len(warnings), 3)
        self.assertIn("one note at a time", " ".join(warnings))
        self.assertIn("nearest 16th", " ".join(warnings))

    def test_a_longer_song_grows_in_every_part(self) -> None:
        result, _, _ = midi_to_song(CLIMB, edited(lambda notes: notes["bass"].append((4, 40, 610, 2))))
        self.assertEqual({len(tokens) for tokens in read_parts(result).values()}, {624})

    def test_an_mp3_is_refused(self) -> None:
        with self.assertRaisesRegex(SongError, "not a MIDI file"):
            midi_to_song(CLIMB, b"ID3\x04" + bytes(100))

    def test_a_missing_file_or_song_is_explained(self) -> None:
        self.assertEqual(song_midi.main(["import", "nowhere/climb.mid"]), 1)
        self.assertEqual(song_midi.main(["export", "nosuchsong"]), 1)


if __name__ == "__main__":
    unittest.main()
