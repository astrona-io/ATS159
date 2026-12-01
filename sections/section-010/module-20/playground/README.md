# Proxies And Load Balancers Playground

Author README for the ungraded playground. The guide is in `docs/overview.md`.

The playground runs one QEMU VM from the `24.04-cks` image of
[qcow2-base-image](https://github.com/astrona-io/qcow2-base-image). The image
reference is set once, in `config.yaml`. `bootstrap/setup.sh` runs inside the
VM as the `astrona` user; the helper functions of
`scripts/ci/lab-files/vm-helpers.sh` are inlined, because astrona copies only
this file into the VM.

The setup adds the dummy interface `lab0` with `10.20.1.11/24` and
`10.20.1.12/24` (also as systemd-networkd files, so it survives a reboot) and
starts two example web servers as the systemd services `backend-web1` and
`backend-web2`: a short Python 3.12 program from the image, no download, that
answers with its name, its address and the `X-Forwarded-For` header it got.
It installs nginx 1.24.0 from the release pocket (pinned in the helpers),
removes the default site and starts nginx with no site, ready for the reverse
proxy the pages build in `/etc/nginx/conf.d/relay.conf`.

The learner logs in as `student` with `astrona ssh astro-ats-159-playground-010-02`.
`validate.sh` only checks the example state; the playground grades nothing.

Not run end to end yet: the outputs on the pages were captured with the same
tool versions in an Ubuntu 24.04 container, in a network namespace built like
the VM.
