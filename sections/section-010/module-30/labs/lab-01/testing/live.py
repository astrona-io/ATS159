# The lab's own checks. check.py runs this file on scout, the grading VM,
# with wants(), command() and on_vm() defined. The page of beacon holds a
# token of this attempt, read from beacon over SSH, so only the real web
# server of this lab passes.
NAME = 'beacon.orbit.lab'
SERVICE = '10.30.2.20'


def beacon_page():
    """The page beacon serves, read from its file on beacon."""
    result = on_vm('beacon', 'cat /var/www/beacon/index.html')
    page = result.stdout.strip()
    assert result.returncode == 0 and page.startswith('Beacon online '), 'Cannot read the page on beacon over SSH; end the lab and start it again'
    return page


def fetch(url):
    """The body of a GET request from scout, or '' when it fails."""
    result = command(['curl', '-s', '--max-time', '5', url], success=False)
    return result.stdout.strip() if result.returncode == 0 else ''


if wants('route-fixed'):
    route = command(['ip', 'route', 'get', SERVICE], success=False).stdout
    assert ' via 10.30.1.20 ' in route, 'scout does not send packets for 10.30.2.20 to 10.30.1.20'
    ping = command(['ping', '-c', '1', '-W', '2', SERVICE], success=False)
    assert ping.returncode == 0, '10.30.2.20 does not answer ping from scout'

if wants('name-fixed'):
    lookup = command(['getent', 'hosts', NAME], success=False).stdout.split()
    assert lookup, NAME + ' does not resolve on scout'
    assert lookup[0] == SERVICE, NAME + ' resolves to ' + lookup[0] + ', not 10.30.2.20'

if wants('firewall-fixed'):
    page = beacon_page()
    assert fetch('http://10.30.1.20/') == page, 'Port 80 on beacon does not answer scout'

if wants('end-to-end'):
    page = beacon_page()
    assert fetch('http://' + NAME + '/') == page, 'http://beacon.orbit.lab/ does not return the page of beacon'
