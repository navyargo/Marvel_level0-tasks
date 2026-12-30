# Task 4: Hack the Hardware

System audit and log processing using only the Linux command line.

## 1. Aim

Inspect a remote Linux machine without a GUI: identify its hardware and kernel, find the processes using memory, store the results securely, and extract errors from a log.

## 2. Environment

The audit was run on a GitHub Codespaces machine (Linux, `x86_64`). The results describe that cloud machine, not my laptop.

## 3. CPU drawings

- **Before studying:** _TODO: add drawing_
- **After studying:** _TODO: add drawing_

## 4. Solving the problem statement

### Step 1: Hardware and kernel

```bash
{
echo "Physical cores: $(lscpu -p=Core,Socket | grep -v '^#' | sort -u | wc -l)"
lscpu | grep -E '^(Architecture|Model name)'
echo "Kernel: $(uname -r)"
} > system_summary.txt
```

| Item | Result |
|---|---|
| Physical cores | 1 |
| Logical CPUs (from the health report) | 2 |
| Architecture | x86_64 |
| CPU model | AMD EPYC 7763 64-Core Processor |
| Kernel | 6.8.0-1073-azure |

The model name says 64 cores because that is the physical server's chip. This virtual machine sees only 1 of those cores, with 2 threads.

### Step 2: Processes using memory

```bash
ps -u "$(id -un)" -o pid,user,%mem,rss,comm --sort=-rss > process_audit.log
```

- `-u` keeps only my user's processes, which leaves out daemons run by other users such as root.
- `--sort=-rss` puts the process using the most physical memory first.

Top three:

| PID | %MEM | RSS (kB) | Command |
|---|---|---|---|
| 1723 | 3.8 | 311656 | MainThread |
| 1788 | 1.9 | 162484 | MainThread |
| 1680 | 1.7 | 139708 | MainThread |

The process using the most memory was **PID 1723**, at about 304 MB.

### Step 3: Secure directory

```bash
mkdir -p ~/workspace/audit_logs
chmod 700 ~/workspace/audit_logs
mv system_summary.txt health_report.txt *.log audit_logs/
```

`700` gives the owner read, write and execute (4+2+1 = 7) and gives the group and others nothing (0). `ls -l` showed `drwx------`.

Git does not store this folder permission, so a fresh clone will not show `700`.

### Step 4: Counting unique errors

The input was a small sample log (`sample.log`) with mixed `[INFO]` and `[ERROR]` lines.

```bash
cat sample.log | grep '\[ERROR\]' | awk -F'] ' '{count[$2]++} END {for (m in count) print count[m], m}' | sort -rn > error_counts.log
```

Result:

```
2 Disk almost full
1 Network timeout
```

## 5. Why these pipes

A pipe (`|`) connects the stdout of one command to the stdin of the next, so no temporary files are needed.

| Stage | What it does | Why it is in this position |
|---|---|---|
| `cat` | Sends the log into the pipeline | Provides the input |
| `grep '\[ERROR\]'` | Keeps only error lines | Filters early, so later stages handle less data. The backslashes make `[` and `]` literal characters |
| `awk -F'] '` | Drops the timestamp and level, then counts each message | Every timestamp is different, so identical errors only match once it is removed |
| `sort -rn` | Sorts by number, largest first | Runs last because it needs the finished counts |

## 6. System calls seen with strace

```bash
strace -e trace=openat,write -o strace_output.log ls
```

**`openat`: opening a file or directory**

```
openat(AT_FDCWD, ".", O_RDONLY|O_NONBLOCK|O_CLOEXEC|O_DIRECTORY) = 3
```

- `ls` asks the kernel to open the current directory (`.`).
- `AT_FDCWD` means the path is relative to the current working directory.
- `O_RDONLY` is read-only, and `O_DIRECTORY` means the call fails if the path is not a directory.
- `3` is the file descriptor returned. 0, 1 and 2 are already used by stdin, stdout and stderr.

**`write`: sending output**

```
write(1, "audit_logs  error_counts.log  he"..., 135) = 135
```

- `1` is stdout, so this is the file list that `ls` displays.
- 135 bytes were requested and 135 were written, so the whole output was sent.
- `strace` shortens long text, which is why the string ends in `...`.

**Other calls in the trace**

- Before opening `.`, `ls` opened shared libraries such as `libc.so.6`, along with locale files.
- Some calls returned `-1 ENOENT` (file not found) for `C.UTF-8`. `ls` then found the same files under `C.utf8`, so these were not real failures.

## 7. Health script

[`system_health.sh`](system_health.sh) reports uptime, core count, memory use from `/proc/meminfo`, and my top processes.

```bash
chmod +x system_health.sh
./system_health.sh
```

| Item | Result |
|---|---|
| Uptime | 0d 0h 28m |
| Physical cores / logical CPUs | 1 / 2 |
| Memory used | 1943 MB of 7942 MB (24%) |

Used memory is calculated as `MemTotal - MemAvailable`. `MemAvailable` includes cache that Linux can release when programs need it, so it is a better guide than `MemFree`.

**Finding:** 24% memory use does not suggest a memory shortage when the report was taken.

## 8. Problems faced

| Problem | Cause | What I did |
|---|---|---|
| `sudo: apt: command not found` | `apt` is a Debian/Ubuntu tool, and I was on macOS | Tried an Ubuntu virtual machine with Multipass |
| Ubuntu image hash did not match | The downloaded image failed its checksum | Tried launching again |
| `Available disk below minimum` | Only about 1.5 GB was free, and the image needed about 3.8 GB | Moved to GitHub Codespaces |
| Git kept asking for a username | The codespace was not signed in for this repo | Signed in with `gh auth login` |

## 9. Screenshots

_TODO: add screenshots of the health report, hardware summary, error counts, strace output and `drwx------` permission_

## 10. What I learned

_TODO: 3 to 4 sentences in my own words_
