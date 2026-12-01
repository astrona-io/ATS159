# Find Three Faults Between Two Hosts

You are logged in to the VM `scout` (`10.30.1.10`). The web server `beacon` has the lab address `10.30.1.20` and the service address `10.30.2.20`, and it serves a page on port `80`. Users on `scout` report that `http://beacon.orbit.lab/` does not load. Three faults are planted on the path. From `scout`, `ssh beacon` opens a shell on `beacon`. Your work folder is `~/fix-159-010-03-01`.

1. Make `scout` reach `10.30.2.20` through `beacon` at `10.30.1.20`.
2. Make the name `beacon.orbit.lab` resolve to `10.30.2.20` on `scout`.
3. Make the web server on `beacon` accept connections on port `80` from `scout`.
4. Make `curl http://beacon.orbit.lab/` on `scout` return the page of `beacon`.

You are done when `astrona submit --watch` shows every check passing. Do not change the web server or its page on `beacon`, and keep SSH to `beacon` working.
