#!/usr/bin/env python3
"""Legt für watch.yml einen Uhren-Simulator an, mit --pair auch ein gekoppeltes iPhone, und startet sie.

    python3 tools/watch_simulator.py 46mm [--pair]      # gibt WATCH=<id> und PHONE=<id> aus
"""
import json
import subprocess
import sys


def simctl(*args: str) -> str:
    return subprocess.run(["xcrun", "simctl", *args], check=True, capture_output=True, text=True).stdout.strip()


def runtime(platform: str) -> dict:
    found = [r for r in json.loads(simctl("list", "runtimes", "-j"))["runtimes"] if r["isAvailable"] and r["platform"] == platform]
    return max(found, key=lambda r: [int(n) for n in r["version"].split(".")])


def create(name: str, platform: str, wanted) -> str:
    rt = runtime(platform)
    device = next(d for d in reversed(rt["supportedDeviceTypes"]) if wanted(d["name"]))
    print(f"{name}: {device['name']}, {platform} {rt['version']}", file=sys.stderr)
    return simctl("create", name, device["identifier"], rt["identifier"])


watch = create("uhr", "watchOS", lambda n: sys.argv[1] in n)
print(f"WATCH={watch}")
if "--pair" in sys.argv:
    phone = create("telefon", "iOS", lambda n: n.startswith("iPhone") and "SE" not in n)
    simctl("pair", watch, phone)
    simctl("boot", phone)
    print(f"PHONE={phone}")
simctl("boot", watch)
