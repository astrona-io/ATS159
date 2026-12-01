#!/usr/bin/env python3
"""Grade a networking lab: bounded command checks and live.py.

Run with no argument to grade the whole lab, or with an outcome id to grade
one outcome. Each `behavior` entry in requirements.json and each
`if wants(...)` block in live.py belongs to one outcome; an entry without an
outcome is a guard and runs for every outcome. config.yaml lists one
validation script per outcome (validation/validate-<id>.sh), each with its
points. The file prints one `PASS:` or `FAIL:` line.

The lab runs in QEMU virtual machines. astrona runs this file inside the
grading VM as the VM administrator user, and the learner works as the
`student` user. Every run first checks that this VM is the lab's own:
vm/install.sh (vm/install-<vm>.sh in a lab with several VMs) writes the lab
name to /etc/astrona-lab, and it must equal "lab" in requirements.json.

In a lab with several VMs, requirements.json names them in "vms" and the
grading VM in "grader". The grading VM reaches the other VMs over SSH as
student (astrona installs that key for the lab's sshAccess), so on_vm()
runs a command on another VM and returns its result.
"""
import json
from pathlib import Path
import subprocess
import sys

DIRECTORY = Path(__file__).resolve().parent
REQUIREMENTS = json.loads((DIRECTORY / 'requirements.json').read_text())
LAB = REQUIREMENTS['lab']
WORKSPACE = REQUIREMENTS['workspace']
VMS = REQUIREMENTS.get('vms', [])
STUDENT = 'student'
MARKER = Path('/etc/astrona-lab')
SELECTED = sys.argv[1] if len(sys.argv) > 1 else None
MATCHED = set()


def wants(outcome):
    """True when this outcome is being graded (or the whole lab is)."""
    if SELECTED is None or SELECTED == outcome:
        MATCHED.add(outcome)
        return True
    return False


def selected(check):
    outcome = check.get('outcome')
    return outcome is None or wants(outcome)


def command(args, *, success=True, cwd=None, timeout=20):
    result = subprocess.run(args, capture_output=True, text=True, timeout=timeout, cwd=cwd)
    if success:
        assert result.returncode == 0, 'Required command failed: ' + ' '.join(args[:4])
    return result


def as_student(*args, success=True):
    """Run a command as the student user, with student's HOME."""
    return command(['sudo', '-u', STUDENT, '-H', *args], success=success)


def on_vm(vm, script, *, success=False, timeout=30):
    """Run a shell command on another lab VM as student (with sudo where the
    command asks for it) and return the whole result."""
    assert vm in VMS, 'Unknown lab VM ' + vm
    return command(['sudo', '-u', STUDENT, '-H', 'ssh', '-o', 'BatchMode=yes', '-o', 'ConnectTimeout=5',
                    vm, script], success=success, timeout=timeout)


def exists(path):
    return command(['sudo', 'test', '-e', str(path)], success=False).returncode == 0


def read(path):
    """The text of a file in the VM; fails the check when it is missing."""
    result = command(['sudo', 'cat', str(path)], success=False)
    assert result.returncode == 0, 'Missing file ' + str(path)
    return result.stdout


def answers(path):
    """key=value lines of an answer file as a dict. Keys are lower case and
    spaces around the = sign are ignored; blank lines and # comments are skipped."""
    values = {}
    for line in read(path).splitlines():
        line = line.strip()
        if not line or line.startswith('#') or '=' not in line:
            continue
        key, _, value = line.partition('=')
        values[key.strip().lower()] = value.strip()
    return values


def require_file(path):
    assert exists(path), 'Missing file ' + str(path)


def ip_json(*args):
    """Parsed JSON output of `ip -j <args>` on this VM."""
    return json.loads(command(['ip', '-j', *args]).stdout or '[]')


def behavior_check(check):
    result = command(check['args'], success=not check.get('denied', False))
    output = result.stdout.strip()
    if 'equals' in check:
        assert output == check['equals'], 'Command returned an unexpected value'
    for marker in check.get('contains', []):
        assert marker in output, 'Command did not return the expected result'
    return result


def main():
    if not MARKER.is_file() or MARKER.read_text().strip() != LAB:
        sys.exit('Refusing to run outside the lab VM ' + LAB)
    for check in REQUIREMENTS.get('behavior', []):
        if selected(check):
            behavior_check(check)
    extra = DIRECTORY / 'live.py'
    if extra.exists():
        exec(compile(extra.read_text(), str(extra), 'exec'), globals())
    assert SELECTED is None or SELECTED in MATCHED, 'Unknown outcome: ' + SELECTED
    print('PASS: ' + (SELECTED or 'every outcome'))


if __name__ == '__main__':
    try:
        main()
    except (AssertionError, KeyError, ValueError, OSError, subprocess.SubprocessError) as error:
        print('FAIL: ' + str(error))
        sys.exit(1)
