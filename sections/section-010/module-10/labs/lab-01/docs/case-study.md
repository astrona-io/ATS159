# Starting Environment

The lab VM runs Ubuntu 24.04 with curl 8.5.0. The web server `relay-web`, nginx 1.24.0, listens on `127.0.0.1` port `8080`. Its paths `/dispatch`, `/old` and `/manifest` and its header `X-Relay-Id` send values that are different in every attempt. The work folder `~/exchange-159-010-01-01` is empty.

Read the status code, the redirect target, the content type and the custom header from the server, and write them to an answer file.
