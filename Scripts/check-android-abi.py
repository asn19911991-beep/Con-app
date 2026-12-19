#!/usr/bin/env python3
"""Verify that every shared object in an Android staging tree matches its ABI."""
import os
import subprocess
import sys

if len(sys.argv) != 4:
    sys.exit("Usage: check-android-abi.py <directory> <abi> <llvm-readelf>")

root, abi, readelf = sys.argv[1:]
expected = {
    "armeabi-v7a": ("ELF32", "ARM"),
    "arm64-v8a": ("ELF64", "AArch64"),
    "x86_64": ("ELF64", "Advanced Micro Devices X86-64"),
}
if abi not in expected:
    sys.exit("Unsupported Android ABI: " + abi)

libraries = []
for current, _, files in os.walk(root):
    libraries.extend(os.path.join(current, name) for name in files if name.endswith(".so"))
if not libraries:
    sys.exit("No .so files found under " + root)

want_class, want_machine = expected[abi]
errors = []
for library in sorted(libraries):
    try:
        result = subprocess.run(
            [readelf, "-h", library], check=True, capture_output=True, text=True
        ).stdout
    except (OSError, subprocess.CalledProcessError) as error:
        errors.append("%s: cannot inspect ELF header (%s)" % (library, error))
        continue

    elf_class = next((line.split(":",  1)[1].strip() for line in result.splitlines()
                      if line.strip().startswith("Class:")), None)
    machine = next((line.split(":", 1)[1].strip() for line in result.splitlines()
                    if line.strip().startswith("Machine:")), None)
    if elf_class != want_class or machine != want_machine:
        errors.append("%s: expected %s / %s, got %s / %s" %
                      (library, want_class, want_machine, elf_class, machine))

if errors:
    sys.exit("\\n".join(errors))
print("%s: verified %d shared libraries as %s / %s" %
      (abi, len(libraries), want_class, want_machine))
