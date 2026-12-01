# The lab's own checks. check.py runs this file with wants(), answers(),
# command(), exists() and read() defined. Each check asks the web server
# itself, so the answers must match the server of this attempt.
ANSWERS = WORKSPACE + '/exchange.txt'
URL = 'http://127.0.0.1:8080'


def answer(key):
    assert exists(ANSWERS), 'Missing ' + ANSWERS
    value = answers(ANSWERS).get(key)
    assert value, 'exchange.txt has no ' + key + '= line'
    return value


def curl(*args):
    """curl -s against relay-web, or a failed check when it does not answer."""
    result = command(['curl', '-s', '-o', '/dev/null', *args], success=False)
    assert result.returncode == 0, 'relay-web does not answer on 127.0.0.1:8080; end the lab and start it again'
    return result.stdout.strip()


if wants('status-code'):
    given = answer('status')
    assert given == curl('-w', '%{http_code}', URL + '/dispatch'), 'status= is not the status code of /dispatch'

if wants('redirect-location'):
    given = answer('location')
    target = curl('-w', '%{redirect_url}', URL + '/old')
    path = target.removeprefix('http://127.0.0.1:8080')
    assert given in (target, path), 'location= is not the Location header of /old'

if wants('content-type'):
    given = answer('content-type').split(';')[0].strip().lower()
    expected = curl('-w', '%{content_type}', URL + '/manifest').split(';')[0].strip().lower()
    assert given == expected, 'content-type= is not the Content-Type of /manifest'

if wants('custom-header'):
    given = answer('relay-id')
    headers = command(['curl', '-sI', URL + '/'], success=False).stdout
    values = [line.partition(':')[2].strip() for line in headers.splitlines()
              if line.lower().startswith('x-relay-id:')]
    assert values, 'relay-web sends no X-Relay-Id header; end the lab and start it again'
    assert given == values[0], 'relay-id= is not the value of the X-Relay-Id header'
