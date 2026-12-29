"""Build a portable Dustline directory for an x86-64 release template.

Example in a clean Godot import:
    python3 tools/portable.py --template /path/to/windows_release_x86_64.exe --out ../build/Windows
    python3 tools/portable.py --template /path/to/linux_release.x86_64 --out ../build/Linux
The resulting armory/ stays next to the executable. The default Windows
and Linux export presets still create self-contained game binaries.
"""
from argparse import ArgumentParser
from pathlib import Path
from shutil import copyfile
from subprocess import run

ROOT = Path(__file__).resolve().parent.parent


def install(src, dst, windows=False):
    dst.parent.mkdir(exist_ok=True, parents=True)
    if windows and src.name in ('Custom.txt', 'PLAY.txt'):
        dst.write_bytes(src.read_text('utf-8-sig').replace('\n', '\r\n').encode('utf-8-sig'))
    else:
        copyfile(src, dst)
    dst.chmod(0o644)


def main():
    cli = ArgumentParser(description=__doc__)
    cli.add_argument('--template', type=Path, required=True)
    cli.add_argument('--out', type=Path, required=True)
    cli.add_argument('--godot', default='godot')
    args = cli.parse_args()
    template, out = args.template.resolve(strict=True), args.out.resolve()
    windows = template.suffix.lower() == '.exe'
    with template.open('rb') as stream:
        header = stream.read(4)
    if not (header.startswith(b'MZ') if windows else header == b'\x7fELF'):
        cli.error('Expected Windows (.exe) or Linux (ELF) export template')
    if ROOT == out or ROOT in out.parents:
        cli.error('The export directory must be outside the Godot project')
    if out.exists() and any(out.iterdir()):
        cli.error('Choose an empty output directory')
    out.mkdir(parents=True, exist_ok=True)
    exe = out / ('Dustline.exe' if windows else 'Dustline.x86_64')
    data = out / 'Dustline.pck'
    run([args.godot, '--headless', '--path', str(ROOT),
         '--export-pack', 'Portable data', str(data)], check=True)
    with data.open('rb') as stream:
        if stream.read(4) != b'GDPC':
            raise ValueError('Game data was not exported correctly')
    data.chmod(0o644)
    for group in ('a', 'bcd', 'efh', 'people', 'fp_detail', 'fp_motion', 'skill_fx'):
        packet = ROOT / 'armory' / (group + '.dlm')
        with packet.open('rb') as stream:
            if stream.read(4) != b'DLM3':
                raise ValueError(f'Expected a local DLM3 file at {packet}')
        install(packet, out / 'armory' / packet.name)
    for name in ('PLAY.txt', 'GODOT-LICENSE.txt', 'GODOT-COPYRIGHT.txt', 'OFL.txt',
                 'docs/Custom.txt', 'docs/equipment.md'):
        install(ROOT / name, out / Path(name).name, windows)
    for folder in ('Routes', 'Tactics'):
        for image in (ROOT / 'docs' / folder.lower()).glob('*.jpg'):
            install(image, out / folder / image.name)
    install(template, exe)
    exe.chmod(0o755)
    print(f'Portable game is ready at {exe}')


if __name__ == '__main__':
    main()
