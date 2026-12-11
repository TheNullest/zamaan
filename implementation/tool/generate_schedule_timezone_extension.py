"""Generate immutable future offset periods from pinned, zic-compiled TZif files.

CPython 3.13's TZif reader and POSIX parser enumerate exact candidate boundaries.
The independently implemented C ZoneInfo API supplies/checks UTC offsets. No
sampling heuristic is used to discover transitions. A private parser API is a
build-time dependency only; a failure stops generation, never runtime fallback.
"""
from __future__ import annotations

import argparse
import hashlib
import io
import json
from datetime import datetime, timedelta, timezone
from pathlib import Path
import sys
import zipfile
from zoneinfo import ZoneInfo
from zoneinfo._common import load_data
from zoneinfo._zoneinfo import _parse_tz_str, _TZStr

VERSION = '2026e'
WHEEL_SHA = 'b683bd1b6659ddcd810ff02ad09ba821d4bf1065072805063eb35c49617905ac'
WHEEL_URL = 'https://pypi.org/project/tzdata/2026.5/'
EPOCH = datetime(1970, 1, 1, tzinfo=timezone.utc)
START = int((datetime(2037, 1, 1, tzinfo=timezone.utc) - EPOCH).total_seconds())
END = int((datetime(2500, 1, 1, tzinfo=timezone.utc) - EPOCH).total_seconds())


def offset_at(zone: ZoneInfo, timestamp: int) -> int:
    """Query the public, UTC-based C implementation without using host rules."""
    offset = (EPOCH + timedelta(seconds=timestamp)).astimezone(zone).utcoffset()
    if offset is None or offset.microseconds:
        raise ValueError('Missing or fractional UTC offset')
    value = int(offset.total_seconds())
    if abs(value) > 26 * 3600:
        raise ValueError('Offset exceeds Zamaan scheduling envelope')
    return value


def periods(raw: bytes, name: str) -> tuple[int, ...]:
    """Return [initial offset, transition seconds, new offset, ...].

    Explicit transitions take precedence through the last recorded instant.
    Only then may the nonempty POSIX footer supply future boundaries. Transition
    times are wall scalars: onset uses the standard offset, end the DST offset,
    including negative DST and non-hour changes. Adjacent-year candidates cover
    signed/out-of-day transition times crossing a UTC year boundary.
    """
    if raw[:5] not in (b'TZif2', b'TZif3', b'TZif4'):
        raise ValueError(f'{name}: expected a 64-bit TZif file')
    indices, explicit, offsets, _, _, footer = load_data(io.BytesIO(raw))
    if not footer:
        raise ValueError(f'{name}: no verifiable future footer')
    if any(a >= b for a, b in zip(explicit, explicit[1:])):
        raise ValueError(f'{name}: unordered explicit transitions')
    rule = _parse_tz_str(footer.decode('ascii'))
    zone = ZoneInfo.from_file(io.BytesIO(raw), key=name)
    last = explicit[-1] if explicit else -10**30
    candidates = {t for t in explicit if START <= t < END}
    # The parser yields exact POSIX wall transition scalars. The public oracle
    # checks offsets independently, rather than trusting a handwritten DST flag.
    if isinstance(rule, _TZStr):
        std = int(rule.std.utcoff.total_seconds())
        dst = int(rule.dst.utcoff.total_seconds())
        for year in range(2036, 2502):
            a, b = rule.transitions(year)
            for t in (a - std, b - dst):
                if last < t and START <= t < END:
                    candidates.add(t)
    # Verify explicit transition types within the generated horizon.
    for t, i in zip(explicit, indices):
        if START <= t < END and offset_at(zone, t) != offsets[i]:
            raise ValueError(f'{name}: explicit transition mismatch at {t}')
    current = offset_at(zone, START)
    result = [current]
    cursor = START
    for t in sorted(candidates):
        if t == START:
            continue
        before, after = offset_at(zone, t - 1), offset_at(zone, t)
        if before != current or offset_at(zone, (cursor + t) // 2) != current:
            raise ValueError(f'{name}: incomplete transition enumeration at {t}')
        if after != current:
            result.extend((t, after))
            current = after
        cursor = t
    if offset_at(zone, END - 1) != current or offset_at(zone, (cursor + END) // 2) != current:
        raise ValueError(f'{name}: incomplete final period')
    return tuple(result)


def generate(names: list[str], read, version: str, provenance: str) -> tuple[str, dict]:
    """Deduplicate identical offset series, retaining each exact linked name."""
    series: dict[tuple[int, ...], int] = {}
    mapping = {}
    for name in sorted(set(names)):
        row = periods(read(name), name)
        if row not in series:
            series[row] = len(series)
        mapping[name] = series[row]
    text = [
        '// GENERATED FILE - DO NOT EDIT. See generate_schedule_timezone_extension.py.',
        '/// IANA release of the future offset data.',
        f"const scheduleExtensionVersion = '{version}';",
        '/// Inclusive UTC start in epoch seconds, including the seam-check year.',
        f'const scheduleExtensionStart = {START};',
        '/// Exclusive UTC end in epoch seconds.',
        f'const scheduleExtensionEnd = {END};',
        '/// Exact IANA name to deduplicated offset-series index.',
        'const scheduleExtensionNames = <String, int>{',
    ]
    for name, i in mapping.items():
        text.append(f'  {json.dumps(name)}: {i},')
    text += ['};', '/// Initial offset seconds followed by UTC transition/offset pairs.',
             'const scheduleExtensionPeriods = <List<int>>[']
    for row in series:
        text.append('  <int>[')
        text.extend('    ' + ', '.join(map(str, row[i:i+10])) + ',' for i in range(0, len(row), 10))
        text.append('  ],')
    text += ['];', '']
    content = '\n'.join(text)
    meta = {'iana_version': version, 'source': provenance, 'start_seconds': START,
            'end_seconds_exclusive': END, 'names': len(mapping), 'unique_series': len(series),
            'offset_changes': sum((len(x)-1)//2 for x in series),
            'generated_sha256': hashlib.sha256(content.encode()).hexdigest(),
            'generator_python': sys.version.split()[0], 'status': 'generated_not_accepted'}
    return content, meta


def main() -> None:
    """Generate only from the reviewed wheel; fixture mode cannot emit a production file."""
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--wheel', type=Path)
    parser.add_argument('--output', type=Path)
    parser.add_argument('--metadata', type=Path)
    parser.add_argument('--fixture-directory', type=Path)
    args = parser.parse_args()
    if sys.implementation.name != 'cpython' or sys.version_info[:2] != (3, 13):
        raise SystemExit('Use CPython 3.13 (build-time tool only).')
    if args.fixture_directory:
        if args.wheel or args.output or args.metadata:
            raise SystemExit('Fixture mode does not write production data.')
        root = args.fixture_directory
        names = [str(x.relative_to(root)).replace('\\', '/') for x in root.rglob('*')
                 if x.is_file() and x.read_bytes()[:4] == b'TZif']
        _, meta = generate(names, lambda n: (root / n).read_bytes(), 'fixture', 'local fixture')
        print(json.dumps(meta, indent=2)); return
    if not all((args.wheel, args.output, args.metadata)):
        raise SystemExit('Supply --wheel, --output and --metadata.')
    digest = hashlib.sha256(args.wheel.read_bytes()).hexdigest()
    if digest != WHEEL_SHA:
        raise SystemExit(f'Wheel checksum mismatch: {digest}')
    with zipfile.ZipFile(args.wheel) as wheel:
        init = wheel.read('tzdata/__init__.py').decode()
        import re
        if not re.search(r"IANA_VERSION\s*=\s*['\"]2026e['\"]", init):
            raise SystemExit('Expected IANA version 2026e.')
        prefix = 'tzdata/zoneinfo/'
        names = [n[len(prefix):] for n in wheel.namelist()
                 if n.startswith(prefix) and not n.endswith('/') and wheel.read(n)[:4] == b'TZif']
        content, meta = generate(names, lambda n: wheel.read(prefix+n), VERSION,
                                 {'wheel_sha256': digest, 'url': WHEEL_URL})
    args.output.write_bytes(content.encode())
    args.metadata.write_bytes((json.dumps(meta, indent=2, sort_keys=True)+'\n').encode())
    print(json.dumps(meta, indent=2))


if __name__ == '__main__':
    main()
