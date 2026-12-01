# Prerequisites

Use astrona and a terminal. Every command runs in a shell on the lab VM (virtual machine), not on your own computer.

Open a shell on the lab VM and move into the lab folder:

```sh
astrona ssh astro-ats-159-lab-010-03-01-scout
cd ~/fix-159-010-03-01
```

You are logged in to the VM `scout` (`10.30.1.10`) as the `student` user, who can use `sudo`. The lab has two VMs that run Ubuntu 24.04. `beacon` (`10.30.1.20`) runs a web server on port `80`; its service address is `10.30.2.20`. From `scout`, `ssh beacon` opens a shell on `beacon` as `student`, who can use `sudo` there too. ping, traceroute, curl, nc, tcpdump, nft and the editor `nano` are installed.
