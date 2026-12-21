#!/usr/bin/env python3
"""Compares two recordings of the same golden trace, to check a re-record changed only what it was meant to.

A trace is a JSON header line, the step-0 state hash, then one "<state hash> <move bits> <flags> #<events hash>" line
per step. Exits 0 when both have the same header, the same number of lines and the same inputs (move bits and flags)
on every step: the autopilot did exactly the same thing, for the same number of frames, to the same outcome. Then
prints the first step whose state hash differs and every step whose events hash differs, for the caller to judge.
Reads only.

Usage: diff_traces.py <old.trace> <new.trace>
"""
import json
import sys


def read(path):
    with open(path) as f:
        lines = f.read().split("\n")
    lines = [l for l in lines if l]
    return json.loads(lines[0]), lines[1:]


def main():
    old_header, old = read(sys.argv[1])
    new_header, new = read(sys.argv[2])
    problems = []
    if old_header != new_header:
        problems.append(f"header differs: {old_header} vs {new_header}")
    if len(old) != len(new):
        problems.append(f"length differs: {len(old) - 1} vs {len(new) - 1} steps")
    first_state = None
    events = []
    for step, (a, b) in enumerate(zip(old, new)):
        fa, fb = a.split(" "), b.split(" ")
        if fa[1:3] != fb[1:3]:
            problems.append(f"step {step}: inputs differ: {fa[1:3]} vs {fb[1:3]}")
            break
        if fa[0] != fb[0] and first_state is None:
            first_state = step
        if fa[3:] != fb[3:]:
            events.append(step)
    print(f"first state change: step {first_state}")
    print(f"event changes: {events}")
    for p in problems:
        print(p)
    sys.exit(1 if problems else 0)


main()
