# HTTP Basics

Almost every service you meet in a Cloud Native system speaks HTTP. A browser loads a page with it, one program calls the API of another with it, and Kubernetes asks a container whether it is healthy with it. When such a call fails, the first job is to see exactly what the client sent and what the server answered. This module teaches you to read that exchange.

You use one tool for all of it: `curl`, a command-line HTTP client that ships with Ubuntu. With the `-v` option, `curl` prints every line of the request it sends and every line of the response it gets. You learn to read the request line, the headers, the status line and the body.

## What you will learn

After this module, you can:

- explain what HTTP is and how a request and a response are built;
- read the output of `curl -v` line by line;
- name the common HTTP methods, such as `GET`, `POST` and `HEAD`;
- explain the five classes of status codes and the common codes 200, 301, 404, 405, 500, 502 and 503;
- read the headers `Host`, `Content-Type`, `Content-Length` and `Location`;
- show only the headers with `curl -I` and `curl -i`, and follow a redirect with `curl -L`.

## How the module is laid out

You start with **Requests And Responses**, which takes one `curl -v` exchange apart line by line. **Status Codes And Headers** explains what the server says in its status line and its headers, and how `curl` shows them. A graded lab follows: you read the status codes and headers of a small web server and write them down.

## Before you start

You should know what a client and a server are, and that a server listens on an IP address and a port, such as `127.0.0.1` and port `8080`. You should also know that TCP is the transport protocol that carries HTTP. Every command in this module works as a normal user.

## Your playground

Your playground is a small Ubuntu 24.04 virtual machine with the web server nginx 1.24.0. nginx listens on the address `127.0.0.1` and the port `8080` only, so it is reachable from inside the playground and not from the network. It serves a status page, a log page, a redirect and a small JSON answer.

Start your playground now and keep it running while you read:

<!-- astrona:playground -->
