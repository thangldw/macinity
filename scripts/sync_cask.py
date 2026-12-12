#!/usr/bin/env python3
"""Write the Homebrew cask's version and sha256 from release.json.

release.json is the record of the published DMG (publishedDMGSHA256), so the cask follows it
instead of being edited by hand. `--check` reports drift without writing and exits 1.
"""
from pathlib import Path
import json
import re
import sys

root = Path(__file__).resolve().parent.parent
release = json.loads((root / 'release.json').read_text())
cask_path = root / 'packaging/homebrew/macinity.rb'
cask = cask_path.read_text()

version, sha = release['version'], release.get('publishedDMGSHA256', '')
if not re.fullmatch(r'\d+\.\d+\.\d+', version):
    sys.exit(f'release.json: unexpected version {version!r}')
if not re.fullmatch(r'[0-9a-f]{64}', sha):
    sys.exit('release.json: publishedDMGSHA256 is missing or not a SHA-256; publish the DMG first')
if release.get('dmg') != f'Macinity-{version}.dmg':
    sys.exit(f"release.json: dmg {release.get('dmg')!r} does not match version {version}")

updated = re.sub(r'^(  version ")[^"]*(")$', rf'\g<1>{version}\g<2>', cask, count=1, flags=re.M)
updated = re.sub(r'^(  sha256 ")[^"]*(")$', rf'\g<1>{sha}\g<2>', updated, count=1, flags=re.M)
if updated.count(f'version "{version}"') != 1 or updated.count(f'sha256 "{sha}"') != 1:
    sys.exit(f'{cask_path.relative_to(root)}: version or sha256 line not found')

if updated == cask:
    print(f'Cask matches release.json ({version})')
elif '--check' in sys.argv[1:]:
    sys.exit(f'{cask_path.relative_to(root)} is out of date with release.json; run scripts/sync_cask.py')
else:
    cask_path.write_text(updated)
    print(f'Updated cask to {version} ({sha[:12]}…)')
