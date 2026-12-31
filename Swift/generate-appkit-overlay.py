#!/usr/bin/env python3
"""Generate what makes GNUstep's AppKit look like Apple's in Swift.

This runs libs-base's Swift/generate-foundation-overlay.py for AppKit: see
there for how it works and what it needs (a Mac with Xcode, and a GNUstep
cross toolchain from ProjectCenter's make-toolchain.sh).  It writes

  Headers/AppKit/AppKit.apinotes
      Apple's Swift names for AppKit's classes, protocols, methods, enums
      and their cases, its nullability and types, and the kind of each enum
      (EnumKind makes an option set of an int-sized enum), with the notes
      kept by hand in Swift/AppKit/manual.apinotes, which win.

  Swift/AppKit/GeneratedProperties.swift
      Apple's properties that GNUstep declares as methods.

  Swift/AppKit/enum-differences.txt
      Where an enum's kind, type or cases differ from Apple's.

It reads the Swift names Foundation's methods have from libs-base's
Foundation.apinotes, since a subclass can't rename an inherited method.

  Swift/generate-appkit-overlay.py --toolchain ~/gnustep-toolchains/debian-trixie-arm64
"""

import argparse
import importlib.util
import sys
from pathlib import Path

GUI = Path(__file__).resolve().parent.parent


def main():
  pre = argparse.ArgumentParser(add_help=False)
  pre.add_argument('--libs-base', type=Path, default=GUI.parent / 'libs-base',
                   help='the libs-base checkout (default: next to this one)')
  known, rest = pre.parse_known_args()
  base = known.libs_base.expanduser().resolve()
  script = base / 'Swift' / 'generate-foundation-overlay.py'
  if not script.exists():
    sys.exit('error: no %s; give libs-base with --libs-base' % script)
  spec = importlib.util.spec_from_file_location('generate_foundation_overlay', script)
  generator = importlib.util.module_from_spec(spec)
  spec.loader.exec_module(generator)
  appkit = generator.Framework(
      'AppKit', 'Swift/generate-appkit-overlay.py',
      include=[GUI / 'Headers', GUI / 'Headers' / 'Additions'],
      folders={'AppKit': GUI / 'Headers' / 'AppKit',
               'GNUstepGUI': GUI / 'Headers' / 'Additions' / 'GNUstepGUI'},
      apinotes=GUI / 'Headers' / 'AppKit' / 'AppKit.apinotes',
      overlay=GUI / 'Swift' / 'AppKit',
      manual=GUI / 'Swift' / 'AppKit' / 'manual.apinotes',
      generate_enums=True,
      inherited_notes=[base / 'Headers' / 'Foundation' / 'Foundation.apinotes'])
  sys.argv[1:] = rest
  generator.main(appkit, description=__doc__.split('\n')[0] +
                 ' (also: --libs-base, the libs-base checkout)')


if __name__ == '__main__':
  main()
