# Forumer on Windows

**Experimental.** Windows x86_64 with [Basecamp 0.4.2](https://github.com/logos-co/logos-basecamp/releases/tag/0.4.2) or later.

## Install

Install both files from the same [Forumer release](https://github.com/bristinWild/forumer/releases), in this order, with Basecamp's Package Manager (install from file):

1. `delivery_module-0.4.2-windows-x86_64-no-rln.lgx`
2. `forumer-<version>-windows-x86_64.lgx`

Logos Storage comes with Basecamp. The packages are not signed; each has a `.sha256` file to compare with.

## Why Delivery comes from here

The official Delivery package requires `rln_module`, which in turn requires `rln_lez_module` and `membership_allocation_client_module`. Those two have no Windows build, so Package Manager can't complete the install ([logos-rln-module #17](https://github.com/logos-co/logos-rln-module/issues/17)).

The build attached here is Delivery v0.4.2 from the official source with one change: `rln_module` is optional. Delivery's own CI builds and tests the same thing on Windows, but doesn't publish it. Use the official package once it installs on Windows; Package Manager may offer to replace this one before then, which would bring the problem back.

## What was checked

An automated run on Windows with Basecamp 0.4.2: Forumer loads, opens its database and joins `logos.dev`. **Not checked:** installing the two files through Package Manager, posting, pictures, the file picker and videos.

## Limits

- **`logos.dev` only.** This is Forumer's default network and runs without RLN. `logos.test` needs RLN, so it does not work on Windows.
- **Not in the catalogue.** Package Manager would offer an install that fails unless this Delivery is already there.
- Forumer releases up to 0.3.0 have a Windows file that a released Basecamp refuses to install.
