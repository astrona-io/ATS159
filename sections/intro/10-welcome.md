# Welcome To The Course

Welcome, and thank you for joining. This course answers three questions that come up every time a web service misbehaves: what exactly did the client send and the server answer, how does a proxy in front of several servers work, and where along the path did the connection break? You will run every command yourself on a practice machine, and you will see the real output of each one.

This page tells you who the course is for, what you will be able to do, and how the course works. Read it once before you start. It takes about five minutes.

## Who this course is for

This course is for people who are new to networks. You do not need to be a programmer or a network engineer. You need to know how to open a terminal, move between folders with `cd`, read a file with `cat` and edit one with `nano`, as taught in Linux Fundamentals. The course explains every network term the first time it appears.

The course is part of the Networking Fundamentals track. At the end of the whole track, you can explain how traffic gets from one computer to another, read IP addresses and DNS names, and find out why a connection is broken by checking one layer at a time. These are the network basics that containers and Kubernetes build on.

## What you will be able to do

When you finish this course, you will be able to:

- Read a full HTTP exchange with `curl -v`: the request line, the headers, the status line and the body, and explain the common status codes.
- Put nginx in front of two web servers as a reverse proxy, spread the requests over both, and pass the address of the client on in `X-Forwarded-For`.
- Find a broken connection layer by layer with `ping`, `traceroute`, `ip route get`, `nc`, `getent`, `tcpdump` and `curl`, and fix a wrong route, a wrong name and a firewall rule.

## Words you will see

A few words come back on almost every page. The course uses the real network terms, because these are the words you meet in the output of commands, in manual pages and in other people's documentation.

- **Host:** any computer on a network, such as a laptop, a server or a virtual machine.
- **Interface:** a network connection of a host, real or virtual, that the operating system can send data through.
- **IP address:** a number that names one interface on a network, such as `192.168.1.20`.
- **Packet:** one small block of data that travels across the network, with the addresses of the sender and the receiver.

Each module defines the other terms it needs when they first appear.

## The examples

The examples use a few made-up hosts with short names, such as `bridge`, `scout` and `relay`, and a made-up domain, `starfleet.lab`. The addresses come from private and documentation ranges that never appear on the public internet, so you cannot reach a stranger's machine by mistake. The names have no technical meaning. They are just easy to tell apart in a command or in its output.

In a lab, the work folder gets a number at the end, for example `fix-159-010-03-01`, so that each lab has its own folder.

## How the course is laid out

The course has one section with a short introduction and a few modules. Each module covers one topic. A module has four kinds of pages. The landing page lists the goals, what you should know first and the order of the parts. The parts do the real teaching, one idea per part. A graded lab comes right after the part it practises. The summary page closes the module and repeats the key ideas.

Each module comes with a playground. A playground is a private, ungraded practice machine that runs on your computer. It is a small Linux virtual machine (a complete computer simulated by a program on your real computer) with the network tools already installed. You use it to follow the hands-on steps in the parts. Most labs run in one virtual machine. A few labs need two or three hosts that talk to each other, so they start two or three small virtual machines joined by their own private lab network. You can try things in the playground without any risk to your lab score.

## How to read a page

Each part reads like a short chapter of a book. It opens with the problem it solves, explains how the network handles it, and then shows it on the playground. You run each command yourself and compare your output with the output on the page. Allow about 15 minutes per part, including the hands-on steps.

Each part ends with a "Common pitfalls" box. It lists the mistakes people make most often with that topic. Read it carefully, because the labs check exactly these details.

When you reach a lab, try to solve the task on your own first. The task says what you start with, what to do and how you know you are done. The platform checks your work when you submit. Open the solution only when you are done or truly stuck.

Ready? The next page shows you how to set up your machine for the course.
