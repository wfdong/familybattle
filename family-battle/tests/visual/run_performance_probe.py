#!/usr/bin/env python3
"""Run one native sample. Use a new process for every sample."""

import argparse
import os
from pathlib import Path
import resource
import shutil
import subprocess
import sys
import time


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("project", type=Path, help="Directory containing project.godot")
    default_engine = os.environ.get("GODOT_BIN") or shutil.which("godot")
    parser.add_argument("--engine", default=default_engine or "/Applications/Godot.app/Contents/MacOS/Godot")
    args = parser.parse_args()

    started = time.monotonic()
    launch_usecs = time.time_ns() // 1000
    run = subprocess.run(
        [args.engine, "--path", str(args.project), "--quit-after", "1800", "res://tests/visual/performance_probe.tscn"],
        env=dict(os.environ, FAMILY_PERF_LAUNCH_USEC=str(launch_usecs)),
        capture_output=True,
        text=True,
        timeout=55,
        check=False,
    )
    elapsed = time.monotonic() - started
    stats = resource.getrusage(resource.RUSAGE_CHILDREN)
    cpu_time = stats.ru_utime + stats.ru_stime
    max_rss = stats.ru_maxrss if sys.platform == "darwin" else stats.ru_maxrss * 1024
    print(run.stdout, end="")
    print(run.stderr, end="", file=sys.stderr)
    print(f"PERF whole_run_sec={elapsed:.3f} cpu_sec={cpu_time:.3f} "
          f"cpu_pct={cpu_time / elapsed * 100:.1f} max_rss_bytes={max_rss}")
    return int(run.returncode != 0 or "PERF PASS" not in run.stdout or "ERROR:" in run.stderr)


if __name__ == "__main__":
    sys.exit(main())
