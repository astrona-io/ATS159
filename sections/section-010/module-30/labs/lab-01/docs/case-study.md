# Starting Environment

The lab has two VMs that run Ubuntu 24.04 on the network `10.30.1.0/24`. `scout` (`10.30.1.10`) is the client. `beacon` (`10.30.1.20`) runs a web server, nginx 1.24.0, on port `80`; its service address `10.30.2.20` is on a dummy interface. Three faults are planted on the path from `scout` to `http://beacon.orbit.lab/`: one in the route, one in the name lookup and one in a firewall. None of them blocks SSH. The work folder `~/fix-159-010-03-01` is empty.

Find each fault layer by layer and fix it, so that the page of `beacon` loads by name on `scout`.
