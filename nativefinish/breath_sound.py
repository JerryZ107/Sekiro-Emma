"""Compare TAE cues with direct FMOD sample names. Run from the repo root."""
import argparse
from pathlib import Path
import struct
import subprocess
import tempfile
import wave
import numpy as np
import timeline


def bank_names(path):
    with path.open('rb') as file:
        magic, version, count, headers, size = struct.unpack('<4sIIII', file.read(20))
        assert (magic, version) == (b'FSB5', 1)
        file.seek(60+headers)
        names = file.read(size)
    for i, pos in enumerate(struct.unpack_from(f'<{count}I', names), 1):
        yield names[pos:names.index(b'\0', pos)].decode(), i


def envelope(decoder, bank, index, target):
    subprocess.run([decoder, '-s', str(index), '-o', target, bank],
                   check=True, stdout=subprocess.DEVNULL)
    with wave.open(str(target), 'rb') as audio:
        assert audio.getsampwidth() == 2
        samples = np.frombuffer(audio.readframes(audio.getnframes()), '<i2').astype(float)
        width = audio.getframerate() // 100 * audio.getnchannels()
    # 10 ms mean-square windows. Onset is -30 dB from the loudest window.
    energy = np.mean(np.pad(samples, (0, -len(samples) % width)).reshape(-1, width)**2, axis=1)
    if not energy.max():
        return 'silent'
    onset = np.flatnonzero(energy >= energy.max() * .001)[0]
    return f'onset +{onset*10}ms, peak +{energy.argmax()*10}ms'


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--tae', type=Path, default=Path('nativefinish/updated.tae'))
    parser.add_argument('--sound', type=Path, default=Path('../../sound'))
    parser.add_argument('--decoder', type=Path, default=Path(
        'D:/game/mod/sekiro-bi-fork/tools.must-gitignore/3-DSA 4.9.9/Res/vgmstream/vgmstream_cmd.exe'))
    args = parser.parse_args()
    timeline.b = args.tae.read_bytes()
    banks = {1: args.sound/'c7400.fsb', 5: args.sound/'main.fsb'}
    catalog = {kind: dict(bank_names(path)) for kind, path in banks.items()}
    with tempfile.TemporaryDirectory() as temp:
        for _, event, start, end, payload in sorted(timeline.events(3040), key=lambda r: r[2]):
            if event not in (96, 128, 131):
                continue
            kind, sound = struct.unpack('<ii', bytes.fromhex(payload))
            if event == 96:
                print(f'{start:.3f}-{end:.3f} FX {kind}')
                continue
            key = {1: 'c', 5: 's'}[kind] + f'{sound:09d}'
            print(f'{start:.3f}-{end:.3f} sound {key}')
            matches = [(name, i) for name, i in catalog[kind].items() if name.startswith(key)]
            if not matches:
                print('  no direct sample name match')
            for name, i in matches:
                print(' ', name, envelope(args.decoder, banks[kind], i, Path(temp)/'sample.wav'))


if __name__ == '__main__':
    main()
