"""Package one architecture-specific launcher and the complete tracked source."""
from pathlib import Path
from io import BytesIO
import tempfile
import argparse
import hashlib
import json
import shutil
import subprocess
import zipfile

VERSION = '1.3.1'
EXECUTABLE = 'Plain Craft Launcher (PCL) Download Fix.exe'
COMPONENT_HASHES = {
    'x64': '27af91e270e554709b048bd32327fefd2dfce5062ae1e8701af7550c6f525f84',
    'ARM64': '37023f8a3451c9234b17ee2089a03dc344ce90d803b5b359cb6c46682b0549b4',
}
WEBP_ARM64_SHA256 = '7a89bb7a6a0c30b5c0f521c2673635381b4e7c916585f4a1f702d3b47f15d5e5'

def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()

def pe_machine(path):
    data = path.read_bytes()
    offset = int.from_bytes(data[0x3c:0x40], 'little')
    if data[offset:offset+4] != b'PE\0\0':
        raise ValueError(f'Invalid PE file: {path}')
    return int.from_bytes(data[offset+4:offset+6], 'little')

def save(path, value):
    path.write_text(json.dumps(value, ensure_ascii=False, indent=2)+'\n', encoding='utf-8')

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--checkout', type=Path, default=Path(__file__).resolve().parents[1])
    parser.add_argument('--output', type=Path, required=True)
    parser.add_argument('--architecture', choices=['x64', 'ARM64'], required=True)
    parser.add_argument('--component', type=Path, required=True, help='Official EasyTier v2.6.4 ZIP for the selected architecture')
    parser.add_argument('--webp-arm64', type=Path, help='ARM64 libwebp v1.6.0 build, required for ARM64 packages')
    parser.add_argument('--webp-source', type=Path, help='pinned libwebp v1.6.0 source archive, required for ARM64 packages')
    args = parser.parse_args()
    repo = args.checkout.resolve()
    directory = args.output.resolve()
    directory.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=directory) as stage:
        package(args, repo, directory, Path(stage))

def package(args, repo, directory, portable):
    assert not subprocess.check_output(['git','status','--porcelain'], cwd=repo).strip(), 'Commit source changes first'
    commit = subprocess.check_output(['git','rev-parse','HEAD'], cwd=repo, text=True).strip()
    if sha(args.component) != COMPONENT_HASHES[args.architecture]:
        raise ValueError('EasyTier component SHA-256 does not match the official pinned architecture build')
    if args.architecture == 'ARM64':
        if not args.webp_arm64 or not args.webp_arm64.is_file() or not args.webp_source or not args.webp_source.is_file():
            raise ValueError('--webp-arm64 and --webp-source are required for a native ARM64 package')
        if sha(args.webp_source) != WEBP_ARM64_SHA256:
            raise ValueError('libwebp source SHA-256 does not match the pinned upstream v1.6.0 archive')
        if pe_machine(args.webp_arm64) != 0xAA64:
            raise ValueError('libwebp.dll is not an ARM64 PE image')
        if not args.webp_arm64.with_name('libsharpyuv.dll').is_file() or pe_machine(args.webp_arm64.with_name('libsharpyuv.dll')) != 0xAA64:
            raise ValueError('libsharpyuv.dll is missing or is not an ARM64 PE image')
    output = repo/'Plain Craft Launcher 2/bin'
    expected_machine = 0xAA64 if args.architecture == 'ARM64' else 0x8664
    for executable in ('Plain Craft Launcher 2.exe', 'PCL.Update.exe'):
        if pe_machine(output/executable) != expected_machine:
            raise ValueError(f'{executable} is not a {args.architecture} PE image')
    for source, destination in ((output/'Plain Craft Launcher 2.exe', portable/EXECUTABLE),
        (output/'Plain Craft Launcher 2.exe.config', portable/(EXECUTABLE+'.config')),
        (repo/'LICENCE', portable/'LICENCE'), (repo/'THIRD_PARTY_NOTICE.md', portable/'第三方版本声明.md')):
        shutil.copy2(source, destination)
    for config in ('PCL.Services','PCL.Link'):
        shutil.copy2(repo/(config+'.example.json'), portable/(config+'.json'))
    shutil.copy2(output/'PCL.Update.exe', portable/'PCL.Update.exe')
    for document, title, old, new in (('usage.md','使用说明.md','(analysis.md)','(项目分析与验证.md)'),
        ('analysis.md','项目分析与验证.md','(usage.md)','(使用说明.md)')):
        (portable/title).write_text((repo/'docs'/document).read_text(encoding='utf-8').replace(old,new), encoding='utf-8')
    component_dir = portable/'组件'
    component_dir.mkdir(exist_ok=True)
    component_name = f'easytier-windows-{"x86_64" if args.architecture == "x64" else "arm64"}-v2.6.4.zip'
    shutil.copy2(args.component, component_dir/component_name)
    if args.architecture == 'ARM64':
        for name in ('libwebp.dll','libsharpyuv.dll','libwebp-COPYING.txt','libwebp-PATENTS.txt'):
            shutil.copy2(args.webp_arm64.with_name(name), component_dir/name)
    runtime_framework = '4.8.1' if args.architecture == 'ARM64' else '4.8'
    architecture = 'windows-arm64' if args.architecture == 'ARM64' else 'windows-x64'
    native_dependencies = (['libwebp v1.6.0 ARM64', 'sharpyuv ARM64', 'EasyTier v2.6.4 ARM64']
        if args.architecture == 'ARM64' else ['embedded libwebp x64', 'EasyTier v2.6.4 x64'])
    save(portable/'PCL.Release.json', dict(version=VERSION, file_version='1.3.1.0', tag='v'+VERSION,
        source_commit=commit, architecture=architecture, runtime_framework=runtime_framework,
        minimum_os='Windows 11 22H2 or newer' if args.architecture == 'ARM64' else 'Windows 10 or newer',
        known_issues=['ui_navigation_stutter', 'microsoft_owner_authorization_required', 'curseforge_key_required'],
        upstream_source_version='2.99.1.1', repository='LGCMcn/Plain-Craft-Launcher-Download-Fix', third_party=True,
        official_release=False, windows_theme='blue', microsoft_app_authorization='owner_application_required',
        native_dependencies=native_dependencies))
    save(portable/'SHA256SUMS.json', {p.relative_to(portable).as_posix():sha(p) for p in sorted(portable.rglob('*')) if p.is_file() and p.name!='SHA256SUMS.json'})
    runtime = directory/f'PCL.DownloadFix.Windows-{args.architecture}.zip'
    with zipfile.ZipFile(runtime,'w',zipfile.ZIP_DEFLATED) as z:
        for file in sorted(portable.rglob('*')):
            if file.is_file(): z.write(file,file.relative_to(portable).as_posix())
    source = directory/'PCL.DownloadFix.Source.zip'
    data = subprocess.check_output(['git','archive','--format=zip','HEAD'], cwd=repo)
    with zipfile.ZipFile(BytesIO(data)) as original, zipfile.ZipFile(source,'w',zipfile.ZIP_DEFLATED) as z:
        for item in original.infolist():
            if not item.is_dir(): z.writestr(item.filename,original.read(item))
    with zipfile.ZipFile(source) as z:
        names = z.namelist()
        assert 'MeloongCore/Shared/MeloongCore.csproj' in names, 'Dependency source must be vendored'
        assert 'scripts/github_release.py' in names and 'tests/SmokeTests.cs' in names
        assert not any(n.startswith(('inspection/','artifacts/','.minecraft/','PCL/')) or 'decompiled' in n for n in names)
        assert z.testzip() is None
        source_file_count = len(names)
    with zipfile.ZipFile(runtime) as z:
        assert z.testzip() is None
        assert json.loads(z.read('PCL.Services.json')).get('CurseForgeApiKey','') == ''
        metadata = json.loads(z.read('PCL.Release.json'))
        assert metadata['architecture'] == architecture
        if args.architecture == 'ARM64':
            assert '组件/libwebp.dll' in z.namelist() and '组件/libsharpyuv.dll' in z.namelist()
    shutil.copy2(repo/'THIRD_PARTY_NOTICE.md', directory/'THIRD_PARTY_NOTICE.md')
    if args.architecture == 'ARM64':
        shutil.copy2(args.webp_source, directory/'libwebp-source-v1.6.0.zip')
    print(json.dumps(dict(directory=str(directory),version=VERSION,architecture=architecture,commit=commit,
        runtime=str(runtime),source=str(source),source_files=source_file_count),ensure_ascii=True))

if __name__ == '__main__':
    main()
