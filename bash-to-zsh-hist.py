#!/usr/bin/env python3
# Convert bash history (stdin) to zsh extended-history format (stdout).
# Based on the approach shared by MBaltz in the bash-to-zsh-hist gist discussion:
# multi-line bash commands are joined, and entries are timestamped to end just
# before the first existing zsh command so that, when the converted bash history
# is placed before the existing zsh history, ordering stays consistent.
#
# Usage:
#   cat ~/.bash_history | python3 bash-to-zsh-hist.py [timestamp_of_oldest_zsh_command]
#
# The optional argument is the epoch timestamp of the oldest entry in the existing
# ~/.zsh_history (install.sh extracts it with sed). Without it, "now" is used.

from sys import stdin, stdout
import sys
import time


def treat_enter(lines):
    # Join multi-line bash commands: continuation lines start with a space.
    # Joined with "\n" so zsh stores/reads them as proper multi-line commands.
    fixed_lines = []
    full_cmd = ""
    count = 0
    while count < len(lines):
        line = lines[count].strip()
        full_cmd = line if full_cmd == "" else full_cmd + "\n" + line
        if count == len(lines) - 1 or not lines[count+1].startswith(" ") or not lines[count].endswith("\n"):
            fixed_lines.append(full_cmd)
            full_cmd = ""
        count += 1
    return fixed_lines


def main():
    first_zsh_cmd = int(time.time())
    if len(sys.argv) > 1 and sys.argv[1].isdigit():
        first_zsh_cmd = int(sys.argv[1])

    # Drop bash's optional "#<epoch>" timestamp marker lines (written when
    # HISTTIMEFORMAT is set) so they don't turn into garbage history entries.
    lines = [l for l in stdin.readlines()
             if not (l.startswith("#") and l[1:].strip().isdigit())]

    entries = treat_enter(lines)
    count_tt = first_zsh_cmd - len(entries)
    for entry in entries:
        stdout.write(": %s:0;%s\n" % (count_tt, entry))
        count_tt += 1


if __name__ == "__main__":
    main()
