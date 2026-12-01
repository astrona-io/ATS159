# Prerequisites

Use astrona and a terminal. Every command runs in a shell on the lab VM (virtual machine), not on your own computer.

Open a shell on the lab VM and move into the lab folder:

```sh
astrona ssh astro-ats-159-lab-010-01-01
cd ~/exchange-159-010-01-01
```

You are logged in as the `student` user, who can use `sudo`. The VM runs Ubuntu 24.04 with curl 8.5.0. The web server nginx 1.24.0 listens on `127.0.0.1` port `8080`. The editor `nano` is installed.
