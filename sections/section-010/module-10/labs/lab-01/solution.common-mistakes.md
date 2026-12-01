---
title: Common Mistakes
order: 2
summary: The mistakes that keep a check red in this lab, and how to fix each one.
---

# Common Mistakes

Each mistake below keeps one check red. The fix is always one command and one edit of `exchange.txt`.

## The status check stays red

You may have written the reason phrase, such as `Not Found`, or the code of another path. Write only the three digits of the status line of `/dispatch`:

```sh
curl -I http://127.0.0.1:8080/dispatch
```

## The location check stays red

You may have followed the redirect with `curl -L` and written the address of the final page, or written `301`. Write the value after `Location:` in the response of `/old`, without `Location:` itself.

## The content type check stays red

You may have read the `Content-Type` of the main page, which is `text/html`, instead of the one of `/manifest`. Ask for `/manifest` itself.

## The relay ID check stays red

You may have written the header name too, as in `relay-id=X-Relay-Id: 9c41e07b`. Write only the value after the colon and the space.

## A line has the wrong form

Each line needs the key, an equals sign and the value, such as `status=404`, with no quotes and no spaces inside the value. Lines in another form are ignored. Print the file with `cat exchange.txt` and fix it with `nano exchange.txt`.
