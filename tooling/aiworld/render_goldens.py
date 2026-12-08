#!/usr/bin/env python3
"""Render the Linux golden inventory and report which baselines were produced.

Rows under the "新截图" heading list goldens that have no baseline yet: their
test files must exist, their images are drawn for the first time.
"""

import json
import os
from pathlib import Path
import re
import shutil
import subprocess

ROW = re.compile(r'^\| \x60(test/[^|\x60]+_test\.dart)\x60 \| [^\n]+? \| ((?:\x60[^|\x60]+\.png\x60)(?:, \x60[^|\x60]+\.png\x60)*) \|$',
                 flags=re.MULTILINE)
NEW_SECTION = '\n## 新截图'


def images_of(rows):
    return [Path(test).parent / image
            for test, column in rows for image in re.findall(r'\x60([^\x60]+)\x60', column)]


def main() -> None:
    root = Path(__file__).resolve().parents[2]
    app = root / 'app'
    out = Path(os.environ['RUNNER_TEMP']) / 'aiworld-goldens'
    out.mkdir()
    inventory = (root / 'docs/aiworld/goldens-to-render-on-linux.md').read_text(encoding='utf-8')
    listed, _, fresh_section = inventory.partition(NEW_SECTION)
    rows = ROW.findall(listed)
    new_rows = ROW.findall(fresh_section)
    images = images_of(rows)
    new_images = images_of(new_rows)
    expected = set(images)
    fresh = set(new_images)
    tests = sorted({test for test, _ in rows + new_rows})
    if len(rows) != 984 or len(expected) != len(images):
        raise SystemExit(f'Expected 984 inventory rows with unique images, found {len(rows)} rows and {len(expected)} images')
    if len(fresh) != len(new_images) or fresh & expected:
        raise SystemExit('New goldens must be listed once and not among the existing ones')
    for path in [*expected, *(Path(test) for test in tests)]:
        if path.is_absolute() or '..' in path.parts or not (app / path).is_file():
            raise SystemExit(f'Invalid or missing inventory file: {path}')
    for path in fresh:
        if path.is_absolute() or '..' in path.parts:
            raise SystemExit(f'Invalid inventory file: {path}')

    temporary = out.parent / 'previous-goldens'
    # A new golden drawn before is moved aside as well, so only this run counts.
    for path in [*expected, *(p for p in fresh if (app / p).is_file())]:
        previous = temporary / path
        previous.parent.mkdir(parents=True, exist_ok=True)
        (app / path).rename(previous)

    try:
        result = subprocess.run(
            ['flutter', 'test', '--no-pub', '--update-goldens',
             '--concurrency=4', '--reporter=github', *tests],
            cwd=app, check=False,
        )
    finally:
        missing = []
        for path in sorted(expected | fresh):
            image = app / path
            if image.is_file():
                target = out / path
                target.parent.mkdir(parents=True, exist_ok=True)
                shutil.copy2(image, target)
            else:
                missing.append(path.as_posix())
                if (temporary / path).is_file():
                    (temporary / path).rename(image)
        total = len(expected) + len(fresh)
        summary = {'listedCases': len(rows) + len(new_rows), 'listedImages': total, 'newImages': len(fresh),
                   'testFiles': len(tests), 'rendered': total - len(missing), 'missing': missing}
        (out / 'inventory-report.json').write_text(json.dumps(summary, indent=2) + '\n', encoding='utf-8')
        print(f'Golden inventory: {summary["rendered"]}/{total} images rendered ({len(fresh)} new)')
    if result.returncode or missing:
        raise SystemExit(result.returncode or 1)


if __name__ == '__main__':
    main()
