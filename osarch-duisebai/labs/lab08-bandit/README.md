# Lab 8 — Bandit 0–12, and your first bash script

Pair: Duisebai / Issayev   Driver first half: Duisebai
Machine: MacBook Pro (macOS, Terminal), SSH to bandit.labs.overthewire.org:2220
Date: 06.12.2026

## What I did

Levels 0–12 of the Bandit wargame. For each level: the command that got me the next password and one sentence of reasoning. No passwords are published.

| Level | Command | Why |
|------:|---------|-----|
| 0 | `ssh -p 2220 bandit0@bandit.labs.overthewire.org` | Bandit runs SSH on port 2220, not the default 22, so the port has to be given with `-p`. |
| 0→1 | `ls`, `cat readme` | The password is in a file in the home directory; `ls` shows the file and `cat` prints it. |
| 1→2 | `ls`, `cat ./-` | The file is called `-`, which `cat` treats as "read standard input"; the `./` prefix makes it an explicit path. |
| 2→3 | `cat "./--spaces in this filename--"` | Spaces split the name into several arguments, so it needs quotes, and the leading `--` would look like an option, so it needs `./`. |
| 3→4 | `ls -a inhere`, `cat inhere/...Hiding-From-You` | The file name starts with a dot, so plain `ls` hides it; `-a` shows all entries. |
| 4→5 | `file ./*`, then `cat ./-file07` | Ten files with names starting with `-`; `file` shows which one is ASCII text while the rest are binary data. |
| 5→6 | `find . -type f -size 1033c ! -executable` | `find` can combine several properties; the `c` suffix is needed so the size is counted in bytes, not 512-byte blocks. |
| 6→7 | `find / -user bandit7 -group bandit6 -size 33c 2>/dev/null` | The file can be anywhere, so the search starts at `/`; `2>/dev/null` hides the "Permission denied" noise. |
| 7→8 | `grep millionth data.txt` | The file is too large to read by eye; `grep` prints only the line with the given word, and the password is on it. |
| 8→9 | `sort data.txt \| uniq -u` | `uniq` only compares neighbouring lines, so `sort` puts duplicates together first and `-u` keeps the line that occurs once. |
| 9→10 | `strings data.txt \| grep "=="` | The file is binary; `strings` extracts the readable text and `grep` keeps the lines with several `=` signs. |
| 10→11 | `base64 -d data.txt` | The content is Base64 (it ends in `=`); `base64` without a flag encodes, so `-d` is needed to decode. |
| 11→12 | `tr 'A-Za-z' 'N-ZA-Mn-za-m' < data.txt` | This is ROT13; `tr` maps every letter to the one 13 places further along the alphabet. |
| 12→13 | `mktemp -d`, `xxd -r`, then repeat `file` → `mv` → `gzip -d` / `bzip2 -d` / `tar xf` until ASCII text, then `cat` | The file is a hex dump compressed several times; `xxd -r` restores the binary and `file` tells which tool unpacks each layer. |

## The script

The commands I typed most often were the SSH connection (port 2220, `bandit<N>@bandit.labs.overthewire.org`) and the `file` check before deciding how to open something. `scripts/bandit.sh` automates the connection: it takes one argument, the level number, and runs `ssh -p 2220 bandit<N>@bandit.labs.overthewire.org`. It refuses with a clear message and exit code 1 if the argument is missing, is not a number, or is outside 0–34.

```bash
chmod +x scripts/bandit.sh
./scripts/bandit.sh 5
./scripts/bandit.sh 6
./scripts/bandit.sh          # refusal: missing argument
./scripts/bandit.sh abc      # refusal: not a number
shellcheck scripts/bandit.sh
```

## Result

`bandit.sh` is executable, connects to the requested level, refuses bad input with an actionable message, and ShellCheck reports no findings. Levels 0–12 were solved in the terminal and are documented above with reasoning.

## What did not work the first time

- **Level 11→12:** I ran `base64 data.txt` without `-d`. It encoded the already-encoded text and produced a longer string. I read `base64 --help`, found `-d` and decoded it properly.
- **Level 12→13:** I ran `mktemp -d` on its own, so the variable `$mytmp` was empty. `cd "$mytmp"` failed with "null directory" and `cp` tried to copy a file onto itself. I was still in the home directory, which is not writable. I fixed it with `mytmp=$(mktemp -d)` and `cd "$mytmp"`.
- **Level 6→7:** I ran `ssh bandit7@...` from inside the Bandit server. The server blocks connections from localhost, so I had to `exit` first and connect again from my own Mac.
- **Level 3→4:** I typed `cat -a inhere` instead of `ls -a inhere`; `-a` is an option of `ls`, not of `cat`, and `inhere` is a directory.

## Evidence

- [evidence/script-run-level-5.txt](evidence/script-run-level-5.txt) — `bandit.sh` connecting to level 5.
- [evidence/script-run-level-6.txt](evidence/script-run-level-6.txt) — `bandit.sh` connecting to a second level.
- [evidence/script-run-no-argument.txt](evidence/script-run-no-argument.txt) — refusals for a missing, non-numeric and out-of-range argument.
- [evidence/shellcheck-clean.txt](evidence/shellcheck-clean.txt) — `shellcheck scripts/bandit.sh` with no findings.
