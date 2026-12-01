# Get Your Machine Ready

This course is hands-on. You run every example yourself on a practice machine on your own computer, so your computer needs a few tools first. This page shows you what to install, how to check that it works, and which commands you will use every day. Plan about 20 minutes for the first setup.

## Install the tools

All practice machines start with `astrona`, the command-line tool of the Astrona platform. It creates a playground or a lab on your computer, connects you to it, grades your work and removes it again. Install `astrona` first. Then let it check and prepare your computer:

```sh
astrona setup
```

The `astrona setup` command shows each step before it runs it and asks you to say yes. On Windows, it prepares WSL 2 (Windows Subsystem for Linux), a small Linux system inside Windows, and installs `astrona` there.

Every playground and lab in this course is a QEMU virtual machine. QEMU is an emulator: a program that runs a complete operating system, here Ubuntu Linux, on your computer. You also need the `oras` tool, which downloads the virtual machine image. On macOS, install both with Homebrew:

```sh
brew install qemu oras
```

On Linux, install the `qemu` and `oras` packages with your package manager, together with `xorriso` or `genisoimage`. You do not need any network tools on your own computer for this course, because every practice machine already has them.

## Check your computer

Before you start your first playground, ask `astrona` to check your computer:

```sh
astrona check
```

The output lists each tool with a ✓ when it is found, or a ✗ when it is missing. The QEMU tools appear under "Optional", but this course needs them. A playground asks for 2 CPUs and 2 GiB of memory. A lab with several hosts starts two or three smaller machines with 1 CPU and 1 GiB each, so close other large programs if your computer is short on memory.

## Start and use a playground

The easiest way to start a playground is from the course website. Sign in once, and then keep your computer connected:

```sh
astrona login
astrona connect
```

The `astrona connect` command keeps a link open between your computer and the website. When you click to start a playground on a course page, the website asks `astrona` to build it on your computer. Only a short list of lab actions can travel over this link: start, status, submit, reset, stop and remove. No shell commands or files are sent. Stop the link with Ctrl+C when you are done.

### The browser workspace

When a playground or a lab starts, `astrona` opens the browser workspace. This is a web page that `astrona` serves from your own computer, and it is where you do the hands-on work in this course. The workspace has a few parts:

- **Task panel (left):** the task text of a lab. In a playground it stays empty, because the steps are on the course page.
- **Terminal tab (right):** a shell on the practice machine, already logged in as the user `student`.
- **The + button:** opens a second terminal, for example to run `astrona submit --watch` in one tab while you work in the other.
- **End playground:** removes the playground and everything in it.

The terminal starts in a working folder that `astrona` uses for its own files. Your projects live in your home folder, so the first command of every exercise moves there with `cd`, for example `cd ~`. The shell in the terminal is `sh`, a plain POSIX shell, so the up arrow for old commands and Tab completion may not work. Type `bash` and press Enter if you want them.

Your shell keeps running when you reload or close the page. If you close the tab by mistake, open the workspace again with `astrona ui`.

### Working from your own terminal

If you prefer your own terminal, that works too. `astrona ssh` and the playground name open the same login as the terminal tab in the workspace.

## Commands you will use every day

You only need a handful of `astrona` commands. Each one takes the name of the playground or lab, or works on the only one that is running.

| Command | What it does |
| --- | --- |
| `astrona ui` | Opens the browser workspace of a running playground or lab again. |
| `astrona list` | Lists every playground and lab on this computer. |
| `astrona status` | Shows the health of a lab, how to connect to it and your last score. |
| `astrona ssh <name>` | Opens a shell on the virtual machine of a playground or lab. |
| `astrona submit --watch` | Grades your lab again and again while you work. It records nothing. |
| `astrona submit` | Grades your lab for real. This ends the attempt and removes the lab. |
| `astrona reset` | Removes a lab and builds it again from the start. |
| `astrona destroy <name>` | Removes a playground or lab and everything in it. |

A playground stays until you remove it. The last page of each module removes the playground of that module for you. A lab is removed when you submit it.

## When a start goes wrong

Most start problems have a simple cause: QEMU or `oras` is missing, the image download was cut off, or the computer does not have enough free memory. Ask `astrona` to find it:

```sh
astrona doctor
```

The `astrona doctor` command checks your computer, the lab configuration and the running lab, and says what is wrong and how to fix it. It only reads; it does not change anything.

If the problem stays, write down the playground or lab name and copy the exact error message. You need both when you report the problem.

Your computer is now ready. The last page of the introduction explains how the course is written and checked, and how to report a mistake.
