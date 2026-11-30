#!/usr/bin/env python3
"""Render the Linux golden inventory and report which baselines were produced."""

import json
import os
from pathlib import Path
import re
import shutil
import subprocess


def main() -> None:
    root = Path(__file__).resolve().parents[2]
    app = root / 'app'
    out = Path(os.environ['RUNNER_TEMP']) / 'aiworld-goldens'
    out.mkdir()
    inventory = (root / 'docs/aiworld/goldens-to-render-on-linux.md').read_text(encoding='utf-8')
    rows = re.findall(r'^\| \x60(test/[^|\x60]+_test\.dart)\x60 \| [^\n]+? \| ((?:\x60[^|\x60]+\.png\x60)(?:, \x60[^|\x60]+\.png\x60)*) \|$',
                      inventory, flags=re.MULTILINE)
    images = [Path(test).parent / image
              for test, column in rows for image in re.findall(r'\x60([^\x60]+)\x60', column)]
    expected = set(images)
    tests = sorted({test for test, _ in rows})
    if len(rows) != 984 or len(expected) != len(images):
        raise SystemExit(f'Expected 984 inventory rows with unique images, found {len(rows)} rows and {len(expected)} images')
    for path in [*expected, *(Path(test) for test in tests)]:
        if path.is_absolute() or '..' in path.parts or not (app / path).is_file():
            raise SystemExit(f'Invalid or missing inventory file: {path}')

    temporary = out.parent / 'previous-goldens'
    for path in expected:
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
        for path in sorted(expected):
            image = app / path
            if image.is_file():
                target = out / path
                target.parent.mkdir(parents=True, exist_ok=True)
                shutil.copy2(image, target)
            else:
                missing.append(path.as_posix())
                (temporary / path).rename(image)
        summary = {'listedCases': len(rows), 'listedImages': len(expected), 'testFiles': len(tests),
                   'rendered': len(expected) - len(missing), 'missing': missing}
        (out / 'inventory-report.json').write_text(json.dumps(summary, indent=2) + '\n', encoding='utf-8')
        print(f'Golden inventory: {summary["rendered"]}/{len(expected)} images rendered')
    if result.returncode or missing:
        raise SystemExit(result.returncode or 1)


if __name__ == '__main__':
    main()
