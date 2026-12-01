---
title: Why Each Step Works
order: 1
summary: What each curl command shows, and what the checks compare.
---

# Why Each Step Works

This page explains what each command of the solution shows and what each check compares. Read it after you finished the lab, or when a check stays red and you want to know why.

## Headers without a body

`curl -I` sends a `HEAD` request. The server answers with the same status line and headers as for a `GET` request, but sends no body. That makes the status code and the headers easy to read. `curl -i` sends a normal `GET` and prints the headers before the body, and `curl -v` prints the request too; all three show the same status code here.

## The status code

The status code is the three-digit number in the first line of the response. `relay-web` answers `/dispatch` with a client error, `403`, `404` or `410`, which changes in every attempt. The `status-code` check asks the server for `/dispatch` with `curl -w '%{http_code}'` and compares the number with your `status=` line.

## The Location header

A `301` response tells the client that the resource has moved, and the `Location` header gives the new address. nginx writes it as a full address, with the scheme, the host and the port. The `redirect-location` check asks the server for `/old` without following the redirect and compares the target with your `location=` line. It accepts the full address or the path alone, such as `/logs-3fa29c/`.

## The Content-Type header

`Content-Type` names the kind of data in the body. `relay-web` sends `/manifest` as `application/json`, `text/plain` or `text/csv`, which changes in every attempt. The `content-type` check compares your `content-type=` line with the type the server sends, without regard to upper or lower case.

## A header of the server's own

HTTP lets a server send headers with names of its own. `relay-web` adds `X-Relay-Id` with a random value to every response, the way many services add a request ID. The `custom-header` check reads the header from a new request and compares its value with your `relay-id=` line.
