# Tahoe Memory Lab

A local macOS memory pressure sampler and guided A/B test. It uses the built-in shell, awk, sysctl, vm_stat and ps. The optional application selection step uses the standard macOS AppKit interface from JavaScript for Automation.

## Run

Extract the full [release](https://github.com/superman2003/tahoe-memory-lab/releases/latest) and open Terminal in that directory. The interactive UI is in Chinese.

```bash
/bin/bash start.command --once
/bin/bash start.command --watch --samples 13 --interval 5 --save
/bin/bash start.command --compare --samples 7 --interval 5
```

- `--once` gives a snapshot. `--watch` samples repeatedly. The default 13 samples span about a minute.
- `--compare` waits between two runs. Change one variable, such as the number of browser windows, then press Return.
- `--focus` asks before requesting a normal quit for each eligible application. Save work first. Return skips the application. The end-of-test prompt can reopen an application but cannot restore unsaved data.
- `--save` creates a new folder on your desktop. Reports contain an OS version, architecture, relative sample times, fixed categories and numbers. Desktop sync services may copy saved files. Review them before sharing.

Look at pressure and swap-out activity over time. Used swap space can remain high after a workload stops. RSS includes shared pages and may overstate memory use. The figures for WindowServer refer to its process, not total GPU memory. A rise in one category can reflect new helper processes.

The [reference build](hardware.md) uses a B760M board, i5-12600KF, 32 GiB DDR4, RTX 5060 and macOS 26.7.4 (25G429). The scripts are independent of that hardware. No EFI, binary drivers, machine identifiers or personal data are distributed.

Run the synthetic tests with `bash tests/run.sh`. On macOS, the suite also samples live system counters without asking apps to quit.
