#!/usr/bin/env python3
"""Run the ogk CLI straight from a checkout without installing it:  python3 scripts/ogk.py doctor"""

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools" / "ogk_cli"))

from ogk.cli import main  # noqa: E402

raise SystemExit(main())
