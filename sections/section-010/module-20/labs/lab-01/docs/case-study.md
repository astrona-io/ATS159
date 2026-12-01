# Starting Environment

The lab has three VMs that run Ubuntu 24.04. `web1` (`10.20.1.11`) and `web2` (`10.20.2.12`) each run a web server, nginx 1.24.0, on port `8080`. Each answers with its name, a token of this attempt and the `X-Forwarded-For` header it received. `relay` is on both networks, as `10.20.1.10` and `10.20.2.10`. nginx 1.24.0 is installed on `relay`, stopped and disabled, with no site. The work folder `~/proxy-159-010-02-01` is empty.

Build a reverse proxy on `relay` that spreads requests over both web servers and passes the client address on.
