# Troubleshooting Toolkit Playground

Author README for the ungraded playground. The guide is in `docs/overview.md`.

The playground runs one QEMU VM from the `24.04-cks` image of
[qcow2-base-image](https://github.com/astrona-io/qcow2-base-image). The image
reference is set once, in `config.yaml`. `bootstrap/setup.sh` runs inside the
VM as the `astrona` user; the helper functions of
`scripts/ci/lab-files/vm-helpers.sh` are inlined, because astrona copies only
this file into the VM.

The setup builds a small routed network inside the VM with network
namespaces: the VM itself is the client `scout` on `lab0` (`10.30.1.10`), the
namespace `gw` routes between `10.30.1.0/24` and `10.30.2.0/24`, and the
namespace `beacon` answers HTTP on `10.30.2.20` port `80` with
`Beacon online` (Python 3.12 from the image, no download). The script
`/usr/local/sbin/lab-network` builds the network, and the systemd services
`lab-network` and `beacon-web` run it at every boot. `/etc/hosts` maps
`beacon.orbit.lab` to `10.30.2.20`. traceroute 2.1.5 is installed from the
release pocket (pinned in the helpers).

The learner logs in as `student` with `astrona ssh astro-ats-159-playground-010-03`.
`validate.sh` only checks the example state; the playground grades nothing.

Not run end to end yet: the outputs on the pages were captured with the same
tool versions in an Ubuntu 24.04 container, in a network namespace built like
the VM.
