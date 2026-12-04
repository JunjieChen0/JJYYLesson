#!/usr/bin/env python3
"""Generate the GitHub Release body and the dist/update.json manifest.

Usage:
  python3 tool/release/build_release_meta.py \
      --apk-dir build/app/outputs/flutter-apk --out-dir <dir> [--tag v1.7.4]

Reads the version from pubspec.yaml and the newest entry of
lib/data/release_notes.dart (they must match), hashes the split APKs and
writes <out-dir>/release_notes.md and <out-dir>/update.json in the format
the in-app updater expects.
"""

import argparse
import datetime
import hashlib
import json
import os
import re
import sys

APKS = ['app-arm64-v8a-release.apk', 'app-armeabi-v7a-release.apk']
CNB_RAW = 'https://cnb.cool/CJJJYY/JJYYLesson/-/git/raw/dist/'
GITHUB_RAW = 'https://raw.githubusercontent.com/JunjieChen0/JJYYLesson/dist/'
DIST_PAGE = 'https://cnb.cool/CJJJYY/JJYYLesson/-/tree/dist'


def fail(msg):
    print(f'::error::{msg}')
    sys.exit(1)


def read_version(pubspec_path):
    with open(pubspec_path, encoding='utf-8') as f:
        m = re.search(r'^version:\s*([0-9][^+\s]*)\+(\d+)', f.read(), re.M)
    if not m:
        fail('Cannot parse version from pubspec.yaml')
    return m.group(1), int(m.group(2))


def read_latest_notes(notes_path):
    with open(notes_path, encoding='utf-8') as f:
        text = f.read()
    start = text.find('entries = [')
    if start < 0:
        fail('Cannot find ReleaseNotes.entries')
    m = re.search(
        r"ReleaseNoteEntry\(\s*versionName:\s*'([^']+)',\s*"
        r"versionCode:\s*(\d+),\s*title:\s*'([^']*)',\s*"
        r"highlights:\s*\[(.*?)\]",
        text[start:],
        re.S,
    )
    if not m:
        fail('Cannot parse the newest ReleaseNoteEntry')
    highlights = re.findall(r"'([^']*)'", m.group(4))
    return m.group(1), int(m.group(2)), m.group(3), highlights


def sha256_of(path):
    h = hashlib.sha256()
    with open(path, 'rb') as f:
        for chunk in iter(lambda: f.read(1 << 20), b''):
            h.update(chunk)
    return h.hexdigest()


def main():
    p = argparse.ArgumentParser()
    p.add_argument('--apk-dir', required=True)
    p.add_argument('--out-dir', required=True)
    p.add_argument('--tag', default='')
    p.add_argument('--pubspec', default='pubspec.yaml')
    p.add_argument('--notes', default='lib/data/release_notes.dart')
    args = p.parse_args()

    version, code = read_version(args.pubspec)
    notes_version, notes_code, title, highlights = read_latest_notes(args.notes)
    if (notes_version, notes_code) != (version, code):
        fail(
            f'release_notes.dart newest entry is {notes_version}+{notes_code}, '
            f'but pubspec.yaml is {version}+{code}; add release notes first',
        )
    tag = args.tag or f'v{version}'
    if tag != f'v{version}':
        fail(f'Tag {tag} does not match pubspec version v{version}')

    assets = []
    for name in APKS:
        path = os.path.join(args.apk_dir, name)
        if not os.path.isfile(path):
            fail(f'Missing APK: {path}')
        assets.append({
            'name': name,
            'browser_download_url': CNB_RAW + name,
            'mirror_urls': [GITHUB_RAW + name],
            'size': os.path.getsize(path),
            'sha256': sha256_of(path),
        })

    lines = [f'### JJYY课表 {tag} 更新内容（{title}）']
    lines += [f'- {h}' for h in highlights]
    lines += ['', '### APK 校验 (SHA-256)', '```text']
    lines += [f"{a['sha256']}  {a['name']}" for a in assets]
    lines += ['```']
    body = '\n'.join(lines)

    manifest = {
        'tag_name': tag,
        'version_code': code,
        'name': f'JJYY课表 {tag}',
        'body': body,
        'html_url': DIST_PAGE,
        'published_at': datetime.datetime.now(datetime.timezone.utc)
        .strftime('%Y-%m-%dT%H:%M:%SZ'),
        'assets': assets,
    }

    os.makedirs(args.out_dir, exist_ok=True)
    with open(os.path.join(args.out_dir, 'release_notes.md'), 'w',
              encoding='utf-8', newline='\n') as f:
        f.write(body + '\n')
    with open(os.path.join(args.out_dir, 'update.json'), 'w',
              encoding='utf-8', newline='\n') as f:
        json.dump(manifest, f, ensure_ascii=False, indent=4)
    print(f'Generated release metadata for {tag} ({code})')


if __name__ == '__main__':
    main()
