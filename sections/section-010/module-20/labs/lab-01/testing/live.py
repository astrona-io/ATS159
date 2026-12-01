# The lab's own checks. check.py runs this file on relay, the grading VM,
# with wants(), command() and on_vm() defined. Each backend answers with its
# name and a token of this attempt, so the checks ask the backends directly
# and compare the answers of the proxy with theirs.
PROXY = 'http://127.0.0.1/'
BACKENDS = {'web1': 'http://10.20.1.11:8080/', 'web2': 'http://10.20.2.12:8080/'}


def fetch(url):
    """The body of a GET request, or None when the server does not answer."""
    result = command(['curl', '-s', '--max-time', '5', url], success=False)
    return result.stdout.strip() if result.returncode == 0 else None


def backend_answers():
    """{name: 'name token'} as each backend answers it directly."""
    found = {}
    for name, url in BACKENDS.items():
        body = fetch(url)
        assert body and body.startswith(name + ' '), name + ' does not answer on port 8080; end the lab and start it again'
        found[name] = ' '.join(body.split()[:2])
    return found


def proxy_answer(known):
    """The body the proxy sends on port 80; fails unless it comes from a backend."""
    body = fetch(PROXY)
    assert body is not None, 'Nothing answers on port 80 on relay'
    assert ' '.join(body.split()[:2]) in known.values(), 'Port 80 on relay does not answer with a page from web1 or web2'
    return body


KNOWN = backend_answers()

if wants('proxy-port'):
    proxy_answer(KNOWN)

if wants('both-backends'):
    proxy_answer(KNOWN)
    seen = {' '.join(proxy_answer(KNOWN).split()[:2]) for _ in range(10)}
    missing = [name for name, answer in KNOWN.items() if answer not in seen]
    assert not missing, 'Ten requests to port 80 never reached ' + ' and '.join(missing)

if wants('forwarded-for'):
    body = proxy_answer(KNOWN)
    forwarded = body.partition('forwarded-for=')[2].strip()
    assert '127.0.0.1' in forwarded.replace(' ', '').split(','), 'The backend got no X-Forwarded-For header with the client address 127.0.0.1'

if wants('enabled'):
    proxy_answer(KNOWN)
    active = command(['systemctl', 'is-active', 'nginx'], success=False).stdout.strip()
    enabled = command(['systemctl', 'is-enabled', 'nginx'], success=False).stdout.strip()
    assert active == 'active', 'nginx is not running on relay'
    assert enabled == 'enabled', 'nginx on relay does not start at boot; enable the service'
