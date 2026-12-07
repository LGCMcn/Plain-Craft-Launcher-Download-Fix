from pathlib import Path
import argparse
import json
import shutil
from zipfile import ZipFile

from package_release import VERSION, save, sha


def main():
    parser = argparse.ArgumentParser(description='Assemble release files from both verified build jobs.')
    parser.add_argument('--commit', required=True)
    parser.add_argument('--x64', type=Path, required=True)
    parser.add_argument('--arm64', type=Path, required=True)
    parser.add_argument('--output', type=Path, required=True)
    args = parser.parse_args()
    output = args.output
    output.mkdir(parents=True, exist_ok=True)
    names = []
    for arch, directory in [('x64', args.x64), ('ARM64', args.arm64)]:
        name = f'PCL.DownloadFix.Windows-{arch}.zip'
        with ZipFile(directory / name) as package:
            metadata = json.loads(package.read('PCL.Release.json'))
        if (metadata['source_commit'], metadata['version'], metadata['architecture']) != (
                args.commit, VERSION, f'windows-{arch.lower()}'):
            raise ValueError(f'Unexpected release metadata in {name}')
        shutil.copy2(directory / name, output / name)
        names.append(name)
    for directory, name in [(args.x64, 'PCL.DownloadFix.Source.zip'),
                            (args.x64, 'THIRD_PARTY_NOTICE.md'),
                            (args.arm64, 'libwebp-source-v1.6.0.zip')]:
        shutil.copy2(directory / name, output / name)
        names.append(name)
    (output / 'SHA256SUMS.txt').write_text(''.join(f'{sha(output / name)}  {name}\n' for name in names),
                                           encoding='utf-8')
    names.append('SHA256SUMS.txt')
    title = 'Plain Craft Launcher (PCL) · Download Fix（第三方） v' + VERSION
    save(output / 'manifest.json', dict(tag='v' + VERSION, version=VERSION, name=title, commit=args.commit,
         assets=[dict(name=name, size=(output / name).stat().st_size, sha256=sha(output / name)) for name in names]))
    notes = Path(__file__).resolve().parents[1] / 'docs' / 'releases' / f'v{VERSION}.md'
    body = notes.read_text(encoding='utf-8').replace('<!-- source-commit -->', f'| 源码提交 | `{args.commit}` |')
    (output / 'release-notes.md').write_text(body, encoding='utf-8')


if __name__ == '__main__':
    main()
