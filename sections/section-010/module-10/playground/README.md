# HTTP Basics Playground

Author README for the ungraded playground. The guide is in `docs/overview.md`.

The playground runs one QEMU VM from the `24.04-cks` image of
[qcow2-base-image](https://github.com/astrona-io/qcow2-base-image). The image
reference is set once, in `config.yaml`. `bootstrap/setup.sh` runs inside the
VM as the `astrona` user; the helper functions of
`scripts/ci/lab-files/vm-helpers.sh` are inlined, because astrona copies only
this file into the VM.

The setup installs nginx 1.24.0 from the Ubuntu 24.04 release pocket (pinned
in the helpers) and serves the site `bridge` on `127.0.0.1:8080` only: a
status page, `/logs/`, a `301` redirect from `/logbook` and a JSON answer at
`/api/health`. It fails the start when the status page does not answer.

The learner logs in as `student` with `astrona ssh astro-ats-159-playground-010-01`.
`validate.sh` only checks the example state; the playground grades nothing.

Not run end to end yet: the outputs on the pages were captured with the same
tool versions in an Ubuntu 24.04 container, in a network namespace built like
the VM.
