# Prerequisites

Use astrona and a terminal. Every command runs in a shell on the lab VM (virtual machine), not on your own computer.

Open a shell on the lab VM and move into the lab folder:

```sh
astrona ssh astro-ats-159-lab-010-02-01-relay
cd ~/proxy-159-010-02-01
```

You are logged in to the VM `relay` as the `student` user, who can use `sudo`. The lab has three VMs that run Ubuntu 24.04. `web1` (`10.20.1.11`) and `web2` (`10.20.2.12`) each run a web server on port `8080`. `relay` reaches `web1` on `10.20.1.10` and `web2` on `10.20.2.10`. nginx 1.24.0 is installed on `relay` but stopped. The editor `nano` is installed.
