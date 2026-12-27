# Forumer

> **v0.3.2, for Logos Testnet v0.4:** [Release notes](docs/releases/v0.3.2.md) · [Architecture](docs/architecture.md) · [Testing](docs/testing.md) · [E3 integration](docs/e3-testing.md) · [Security](docs/security.md). Windows support is experimental and installs differently: see [Windows](docs/windows.md). Images need a Basecamp that includes the image provider; see [Basecamp compatibility](#delivery-module-compatibility).

**A private, serverless discussion forum for Logos Basecamp.**

Forumer lets people discuss any topic (politics, privacy, campus life, technology) without a central server, without an account tied to their real identity, and without one profile that links everything they say. Posts travel peer to peer over **Logos Delivery**; everything else (identities, the post log, unsent posts) stays on the user's own device.

Built for [λPrize LP-0026: Forum App](https://github.com/logos-co/lambda-prize/blob/master/prizes/LP-0026.md). Forked from [jzaki/forum-sample-app](https://github.com/jzaki/forum-sample-app).

> **Demo video:** [watch the end-to-end walkthrough](https://youtu.be/Tc-MUpDcn7M) (about 14 min: install from the catalog, accounts, topics and replies, personas, links, offline, history, flood control).
>
> **Install in Basecamp:** Settings → Package Repositories → add `https://apps.bristinborah.com/logos-repo.json`, then Package Manager → Social → Forumer → Install. Forumer needs the Delivery module 0.4.2 or a later 0.4 version, which Package Manager installs with it. **On Windows** the steps differ: see [Windows](docs/windows.md). Images need a Basecamp that includes the image provider (https://github.com/logos-co/logos-basecamp/pull/514).

> **Status:** working and in active development. This README describes what is built today. Planned features are marked **(planned)**. The original design document is kept in [`docs/Forumer-description.md`](docs/Forumer-description.md).

---

## Contents

1. [Features](#1-features)
2. [Quick start](#2-quick-start)
3. [Using Forumer](#3-using-forumer)
4. [How it works](#4-how-it-works)
5. [Identity and privacy](#5-identity-and-privacy)
6. [Posts and threads](#6-posts-and-threads)
7. [Network and sync](#7-network-and-sync)
8. [Flood control](#8-flood-control)
9. [Threat model](#9-threat-model)
10. [Design decisions and findings](#10-design-decisions-and-findings)
11. [Repository layout](#11-repository-layout)
12. [Testing](#12-testing)
13. [LP-0026 requirements](#13-lp-0026-requirements)
14. [Roadmap](#14-roadmap)
15. [Credits and license](#15-credits-and-license)

---

## 1. Features

| Feature | What it does |
|---|---|
| **Accounts** | Several accounts per device, each with its own password. An account is one secret master key that is never published. |
| **Recovery phrase** | 24 words (BIP-39 encoding) bring an account back on any device. |
| **Personas** | Public identities derived from the master key. Nobody can tell two personas belong to the same account. |
| **Identity rotation** | *Keep* one persona, rotate *Manually*, or *Auto*: a new persona for every post. |
| **Disclosure per post** | Post as your persona (`fr:7Q4K-M2XD`), under an alias, or fully anonymously. |
| **Topics and replies** | Topics tagged with up to 3 domains. Replies nest two levels deep. |
| **Domains** | Follow the domains you care about; the home page shows *All* and *Followed* side by side. Starter domains (`#logosdevs`, `#lambdabuilders`, `#testnet-help`, `#privacy`, `#tech`) are offered even before anyone has posted in them, and a new topic started from a domain's page is posted there. |
| **Private forums** | Create a forum only people with its invite link can read. Everything posted there is encrypted on the network with a key that only the link carries; relays and store nodes see ciphertext on an opaque topic. Personas, aliases, anonymous posting and flood limits work as in public. See [Private forums](#private-forums). |
| **Search** | ⌘K / Ctrl+K searches every post on the device. |
| **Shareable links** | *copy link* on a thread or a #domain gives a `basecamp://` link. Clicked in a browser or chat app, Basecamp 0.3.1+ opens it in Forumer; pasted into Forumer's search box it works on any version. The link names the post, never who shared it, and a reader who doesn't hold the thread yet asks peers for every post from the day before it to about a week after, so nobody learns which thread was opened. See [Sharing links](#sharing-links). |
| **Post status** | Every post you write shows *sending… → live*, or *failed* with retry. |
| **Outbox** | Posts that couldn't be sent are kept on disk (encrypted, per account) and retried automatically while the account is unlocked, even after a restart. |
| **Offline catch-up** | Posts written while you were offline arrive when you come back. |
| **Full history** | A newcomer gets the whole forum, not just the last two days. On joining, Forumer asks the network's own **store nodes** for what they kept, so this works even when nobody else is online; older posts are fetched from peers a week at a time, back to the oldest post anyone holds. |
| **Formatting** | Topics and replies are written in Markdown with a toolbar (headings, bold, italic, code, lists, quotes, links), ⌘B / ⌘I / ⌘E, and a Write / Preview switch. Images and HTML in posts are never loaded, so reading a post can't reveal your IP address to its author. Clicking a web link shows its full address with a *copy link* button: Basecamp doesn't let apps open web pages. |
| **Replies to you** | A badge and a list of replies to your posts and new replies in threads you started or joined, plus a notice when one arrives. Worked out on your device only — it even works for posts you made anonymously, and nobody can tell who was notified. |
| **Missed tab** | Your unsent posts, posts written while this device was away (since it last synced; a new device has none), plus a *Catch up* button. |
| **My posts** | Everything this account wrote, under any persona. Only you can see this list. |
| **Flood control** | Proof-of-work on every post, hourly limits per persona and per account, with a counter in the composer. |
| **Backup & restore** | Show the recovery phrase (password required), or restore an account from one. |
| **Night-city theme** | Dark and light palettes with Chakra Petch and Share Tech Mono; delivery states colour-coded (sending, live, failed). |
| **Images** | Attach up to 4 pictures to a topic or reply. They are re-encoded on your device (location, camera and other metadata never leave it), encrypted, and stored in **Logos Storage**; the post carries their IDs. Readers see a preview the moment a thread opens, and the full picture is fetched in the background (or on a click, with *previews only* chosen in Settings); it is shown only if it is exactly what the author signed. See [Images](#images). |
| **Video** | Attach one video (MP4 or WebM, up to 25 MB) to a topic or reply, instead of pictures. It is encrypted and stored in **Logos Storage** like a picture, but it is sent as it is: it is not re-encoded, so the file's own metadata stays in it. There is no preview; the card shows the size and fetches the video only when you click it, then opens it in your system player. See [Video](#video). |
| History snapshots via Logos Storage | **(planned)** — see [§10](#10-design-decisions-and-findings) |
| Private messages between personas | **(planned)** |
| Mute a persona / hide a post | **(implemented)** |

---

## 2. Quick start

### Prerequisites

- **Nix** with flakes enabled (`experimental-features = nix-command flakes`)
- macOS (Apple Silicon) or Linux (x86_64 / arm64)

### Build and run

```bash
git clone https://github.com/bristinWild/forumer
cd forumer
nix build -L       # build the module
nix run            # run Forumer in a standalone Basecamp window
```

The first build downloads the Logos modules (delivery, storage) and can take a while.

Build inputs: logos-module-builder **0.3.2**, delivery_module **v0.4.2**, storage_module **v3.2.0**. `metadata.json` declares **Delivery ~0.4.2** and **Storage ^3.1.1** as runtime dependencies, for Logos Testnet v0.4 and Basecamp 0.4.2.

On macOS the first launch asks whether to accept incoming network connections: choose **Allow** (the delivery and storage nodes listen for peers).

### Two instances on one machine (end-to-end test)

```bash
./scripts/two-instances.sh
```

This starts two independent instances, each with its own data folder (`~/forumer-test/a` and `~/forumer-test/b`, set through `LOGOS_USER_DIR`). They have separate accounts, post logs and network identities, so they behave like two different people. Set `FORUMER_TEST_DIR` to use another folder.


On macOS, `nix run` and `./scripts/two-instances.sh` did not work on the Mac we tested 0.3.0 on (the build failed at the Metal shader compiler). There, the end-to-end test used the Basecamp 0.4.0 Portable build, started once per instance, each in its own Terminal tab:

```bash
FORUMER_NETWORK=logos.dev /path/to/LogosBasecamp.app/Contents/MacOS/LogosBasecamp --user-dir ~/bc-a
FORUMER_NETWORK=logos.dev /path/to/LogosBasecamp.app/Contents/MacOS/LogosBasecamp --user-dir ~/bc-b
```

Install the Forumer package in each window and create one account in each. Every folder keeps its own modules, plugins and data. To get a `backend.log` of the sync activity, create an empty file named `debug-log` in `<folder>/module_data/forumer/` before starting.

> Never run two instances on the **same** data folder: they would share one post log and one network identity.

> Storage keeps one config per computer (`$HOME/.logos_storage`), not one per data folder, so two instances on the same machine also need different `HOME` folders for their storage nodes to start. Give the second instance its own, for example `HOME=/tmp/home-b`.

To start again from nothing: `rm -rf ~/forumer-test`.

### Unit tests

```bash
./scripts/test-core.sh
```

This builds `forumer_core` and runs the unit tests (the exact number depends on the checked-out revision). It needs only Nix; cmake, the compiler, libsodium, SQLite and nlohmann/json come from nixpkgs. Set `FORUMER_NO_NIX=1` to use the system's own instead.

### Install in Basecamp (no build needed)

Forumer is served pre-built from its own Logos module catalog, [`bristinWild/bristin-catalog`](https://github.com/bristinWild/bristin-catalog), made from the official [`logos-modules-release-base`](https://github.com/logos-co/logos-modules-release-base):

1. In Basecamp: **Settings → Package Repositories → Add a repository**, and paste
   ```
   https://apps.bristinborah.com/logos-repo.json
   ```
2. **Package Manager → Social → Forumer → Install.** The catalogue provides the latest Forumer release. Runtime requirements are `delivery_module` (~0.4.2) and `storage_module` (^3.1.1); Package Manager installs the RLN modules that Delivery 0.4 depends on. See [Delivery Module compatibility](#delivery-module-compatibility) if Package Manager reports a conflict.
3. Open **Forumer** from the sidebar.

Packages are built for macOS (Apple silicon) and Linux (x86_64). Forumer 0.3.2 was tested on Basecamp 0.4.2; on Delivery 0.3.x use Forumer 0.2.7.

**If the install says "Download failed".** Basecamp downloads `delivery_module` (about 100 MB) from GitHub with the app, and on a slow connection its downloader can give up before it finishes. Two things help:

**If the install says "Download failed".** Basecamp downloads `delivery_module` (about 100 MB) from GitHub with the app, and on a slow connection its downloader can give up before it finishes. Delivery 0.4 also brings the RLN modules (`rln_module`, `rln_lez_module`, `membership_allocation_client_module`), even on `logos.dev`, so there is more to download than before. Leave them ticked. If it keeps failing, install from files instead with `lgpm`, the Logos package manager's command line. Download  `forumer-<version>-<platform>.lgx` from this repo's [Releases](https://github.com/bristinWild/forumer/releases) and the matching `delivery_module` and `storage_module` packages from the official Logos catalog, then, with Basecamp closed:

  ```bash
  lgpm --modules-dir    ~/.local/share/Logos/LogosBasecamp/modules \
       --ui-plugins-dir ~/.local/share/Logos/LogosBasecamp/plugins \
       --allow-unsigned install --file delivery_module-<version>.lgx
  # the same for storage_module-<version>.lgx and forumer-<version>-<platform>.lgx
  ```

  Those are Basecamp's folders on Linux; on macOS use the `modules` and `plugins` folders of Basecamp's own data folder. `--allow-unsigned` is needed because Forumer's packages aren't signed yet.

### Build the package yourself

```bash
nix build .#lgx-portable
```

This produces a self-contained `.lgx` package for Basecamp's package manager.

---

## 3. Using Forumer

1. **Create an account.** Choose a name and a password, then **write down the 24-word recovery phrase**. Without the password *and* the phrase, the account cannot be recovered.
2. **Home** shows two columns: *All domains* and *Followed domains*. Pick a domain chip and press **+ follow #domain**.
3. **New topic** (Ctrl+N): title, optional message, up to 3 domains (pick or type, comma-separated), and how to post: *persona*, *alias* or *anonymous*. The counter under the form shows how many topics you have left this hour.
4. Open a topic and **reply**. Press *reply* under a reply to answer it; the answer opens a sub-thread under that reply.
5. Watch the tag next to your post: **sending…** turns **live** once the network confirms it.
6. **Profile & personas:** see your current persona, rotate it, and choose the rotation policy (*keep / manual / auto*), the default way to post, and your alias.
7. **Offline:** post while disconnected and the post waits in **Missed → outbox**; it goes out automatically when you reconnect (or press *retry*). Close the app, post from the other instance, reopen: the missed posts arrive within seconds.
8. **My posts** lists everything this account wrote, whichever persona it used.
9. **Backup & restore:** show your phrase, or restore an account on another instance.
10. **Lock** (bottom of the sidebar) locks the account again.
11. **Images:** in the new-topic sheet or under a reply, press **attach images or a video** under the title and choose them in the system's file picker, or drop them on the composer. (The picker runs as its own program - `osascript` on macOS, `zenity` or `kdialog` on Linux - because inside Basecamp the view is drawn offscreen and a dialog opened from it would take it down.) The first time, the storage node starts (about two minutes); each picture then uploads, and **post** turns on once all of them are *ready*. In a thread, each image shows its preview at once and the full picture replaces it when the download finishes (often a minute or more; with *previews only* chosen in Settings, click the picture to fetch it). For a video, choose or drop an MP4 or WebM (up to 25 MB, one per post, not together with pictures). In a thread, click the video card to fetch it, then press **open video** to play it in your system player.).
12. **Private forums:** in the sidebar under *forums*, **new private forum** asks for a name and gives you an invite link to send to the people you want in. They open the link (or paste it into search, or press **join** and paste it), confirm, and the forum appears in their sidebar. On the forum's page, **copy invite link** gives the link again and **leave** removes the forum and its posts from this device.

### Sharing links

Open a thread and press **copy link**, or pick a domain chip on Home (for example `#lambdabuilders`) and press **copy link** next to *follow*. You get a link like

```
basecamp://intent/forumer.open?p=eyJkb21haW4iOiJsYW1iZGFidWlsZGVycyJ9
```

Post it anywhere: Discord, a chat, a web page.

- **Clicking it** (Basecamp 0.3.1 or newer) opens Basecamp, which hands it to Forumer through the `forumer.open` intent that `metadata.json` declares. A thread link opens the thread; a domain link opens Home filtered on that domain, with *follow* one click away. A link opened while the account is locked opens after unlocking.
- **Pasting it** into Forumer's search box (⌘K) does the same on any Basecamp version. A bare 32-character topic id works too.

What a link carries, and why it is safe to share:

| | |
|---|---|
| Thread link | `{"topic": "<post id>", "day": <days since 1970>}`, base64url |
| Domain link | `{"domain": "<name>"}` |
| Who shared it | Not in the link. A post id is a hash of the post itself. |
| Who opened it | No server is involved: the link only tells your own Basecamp what to show. |
| What the network learns | If you don't hold the thread yet, Forumer asks peers for every post from the day before it to about a week after (the ordinary history range request), not for that one post. |
| Invite link | `{"invite": "<forum key>", "name": "<forum name>"}`. Unlike the others, an invite is a secret: it **is** the forum's key. |
| Untrusted input | Anyone can write a link. Basecamp checks the payload against the declared parameters, and Forumer checks it again (`src/qml/links.js`): only a 32-hex id, a day number, a domain name, or a 43-character key with a name are accepted. An invite is never joined without asking. |

---

## 4. How it works

### Components

```
┌─ Basecamp ───────────────────────────────────────────┐
│  QML view (src/qml)                                   │
│    ForumStore.qml - the view's data layer             │
│        │  Qt Remote Objects (src/forumer.rep)         │
└────────┼──────────────────────────────────────────────┘
┌────────▼──────────────────────┐      ┌──────────────────┐
│ ui-host: ForumerBackend (C++) │─────▶│ delivery_module  │──▶ Logos Delivery (posts, sync, history)
│   links forumer_core          │      └──────────────────┘
│                               │      ┌──────────────────┐
│                               │─────▶│ storage_module   │──▶ Logos Storage (images)
└───────────────────────────────┘      └──────────────────┘
```

| Part | Role |
|---|---|
| **`lib/forumer_core`** | The forum engine as a plain C++20 library with no Qt and no UI: identity, vault, recovery phrase, encrypted account files, signed posts, proof-of-work, post log, sync rules, thread rules, flood control, private forums, image and video sealing. It is reusable by any other app (a bot, a CLI, another UI) and fully unit-tested. |
| **`src/forumer_backend.*`** | The Basecamp backend. It wires `forumer_core` to `delivery_module` and `storage_module`, runs the timers (digests, retries, history, quota) and exposes state to the view through the `.rep` contract. `src/image_prep.*` re-encodes attached pictures. |
| **`src/qml`** | The interface. `ForumStore.qml` turns the backend's properties and signals into what the screens show. |

Forumer is one `ui_qml` module. The engine is a separate library inside it, not a separate Logos module, so it builds and ships as one package and can still be reused.

### Data on disk

Everything lives under the instance's data folder: `$LOGOS_USER_DIR/module_data/forumer/` when Basecamp sets one, otherwise the system's app-data folder.

```
forumer/                       (0700; every file below is 0600)
├── accounts/
│   ├── accounts.json          accounts, their names, which one is selected
│   └── <account id>/
│       ├── vault.json         master key, encrypted with the password
│       ├── state.enc          rotation policy, persona counter, alias, followed domains, private forums and their keys (encrypted)
│       └── own.enc            which posts this account wrote, their send state, replies read (encrypted)
├── media/tmp/                 a picture being uploaded or fetched (encrypted), deleted once done
├── media/play/                a video opened from a card (decrypted, owner-only), deleted at the next launch
├── storage/                   this device's Logos Storage node (encrypted image blobs only)
├── media-rehost               whether fetched images are offered to others ("1"/"0")
├── media-autofull             whether full images load when a thread opens ("1"/"0")
├── network                    the chosen network (logos.dev / logos.test)
├── peer_id                    a random id for this install (reliable channels only; never linked to an account)
└── posts/
    └── posts.sqlite3          every verified post (at most 50,000; the oldest beyond that are pruned at start), image previews, history progress; a private forum's posts are stored encrypted with its key
```

`state.enc` and `own.enc` are encrypted (XChaCha20-Poly1305) under a key derived from the account's master key, bound to the account and to the file's purpose. While an account is locked, nothing on disk says which posts it wrote, links its personas, or reveals its alias; only its name (shown on the lock screen) is readable. The unlocked account's list of its own posts and its outbox live in memory only (temporary tables), and are saved back to `own.enc`.

Upgrading from 0.2.2, which kept the account state and the outbox in clear: each account's data moves into its encrypted files the first time it is unlocked, and the clear tables are dropped from the post log once every account has moved.

---

## 5. Identity and privacy

### Account and master key

An account is 32 random bytes, the **master key**. It never leaves the device except as the recovery phrase, and it never signs anything public.

| Item | How |
|---|---|
| At rest | password → **Argon2id** (3 passes, 256 MiB) → key → **XChaCha20-Poly1305** encrypts the master key. Salt, nonce and cost settings are stored with the vault. |
| Unlock | Needed on every start. The master key is kept in memory only while unlocked. |
| Recovery phrase | The 32 bytes as **24 BIP-39 words** with a checksum, so a mistyped word is caught. It is not a crypto-wallet phrase. Words can be shortened to their first 4 letters. |
| Change password | Re-encrypts the same master key; personas don't change. |

### Personas

```
persona_seed[i] = KDF(master key, id = i, context = "frmrpers")     (libsodium crypto_kdf)
persona_key[i]  = Ed25519 key pair from persona_seed[i]
fingerprint     = "fr:" + first 40 bits of BLAKE2b(public key), Crockford base32   e.g. fr:7Q4K-M2XD
```

Personas are derived, so the recovery phrase brings all of them back, and **My posts** is rebuilt on a new device as the account's posts arrive from the network. Without the master key, two personas cannot be linked.

Anonymous posts are signed with one-time keys derived from a random 64-bit id under their own context (`frmranon`), never from the persona counter: a restore can never hand one out again, and they are not recovered into **My posts**.

**Restoring on a new device.** The new device doesn't hold the account's history yet, so it can't know which personas were already used. Until history has synced from at least one peer, posting waits (the composer says why, with a *post anyway* option); as posts by the account's personas arrive, it resumes as the newest one, never one the user had rotated away from. Persona recovery scans up to 1,000 unused indices ahead.

### Rotation policy

| Policy | Which persona signs the next post |
|---|---|
| **Keep** | Always the same one: a stable public identity. |
| **Manual** | The same one until you press *rotate*. |
| **Auto** | A new persona for every post and reply. |

### Disclosure per post

| Choice | Signed by | Readers see | LP-0026 wording |
|---|---|---|---|
| **Persona** | the policy's persona | `fr:7Q4K-M2XD` | "unique id" |
| **Alias** | the policy's persona | `night owl · fr:7Q4K-M2XD` | "alias (alongside optional uid)" |
| **Anonymous** | a one-time key, never reused | `Anonymous` | "without revealing any id" |

Every post is signed, so it can't be forged or altered. Only *persona* and *alias* make posts recognisable as coming from the same author.

---

## 6. Posts and threads

### Signed envelope

Every topic and reply is an immutable, self-checking JSON document:

```
canonical = all fields except nonce, sig and id; keys sorted, no whitespace
nonce     : BLAKE2b(canonical || nonce) has at least N leading zero bits   (proof-of-work)
sig       = Ed25519(persona, canonical || nonce)
id        = hex(BLAKE2b-128(canonical || nonce || sig))                    (content address)
```

Fields: `v`, `kind` (post / reply), `forum`, `root`, `parent`, `title`, `body`, `domains`, `media`, `ts`, `pk` (persona public key), `disc` (disclosure), `alias`, `fp` (show fingerprint), `pow` (bits), plus `nonce`, `sig` and `id`.

Anyone can check, without trusting the sender, that a post was written by the key it carries, wasn't changed, paid its proof-of-work and has the id it claims. Re-sending a post sends identical bytes, so duplicates are harmless.

| Limit | Value |
|---|---|
| Title / body | 200 / 10,000 bytes of UTF-8 (a Latin letter is 1, accented and non-Latin letters 2–4, an emoji 4); the composer counts them as you type |
| Domains per topic | 3, normalised to `[a-z0-9-]`, 2–32 characters; the composer shows what a domain becomes (`café` → `#caf`) and refuses a topic none of whose domains survive |
| Alias | 32 bytes; always shown with its fingerprint; can't contain `fr:`, `·`, or invisible / direction-changing characters, or be `Anonymous` |
| Whole envelope | 16 KB (media travels by reference, never inline) |
| Proof-of-work | 16 bits (persona/alias; 18 for a persona's first post), 20 bits (anonymous) |
| Clock | posts dated more than 10 minutes in the future are refused |

### Two-level threads

```
topic
├─ reply              level 1: answers the topic
│  ├─ reply           level 2: the sub-thread of that reply
│  └─ reply           (answering a level-2 reply also lands here)
└─ reply
```

Each reply carries `root` (the topic) and `parent` (what it answers), so anyone holding the parent can check where it belongs. A reply that arrives before its parent is shown at level 1 until the parent turns up.

### The post log

`posts.sqlite3` is **append-only**: a post is stored once under its id, and nothing that arrives later can change or remove it. Strangers can add posts (after verification) but cannot overwrite anyone else's.

---

## 7. Network and sync

### One content topic

```
/forumer/3/public/proto          (LIP-23 format)
```

Every public post goes on one shared topic. Domains are filtered on the device, so the network can't see which domains someone reads. Each private forum has a topic of its own ([below](#private-forums)).

### Private forums

A private forum is a 32-byte random key, made by whoever creates it and handed to others in an invite link. Everything else follows from the key (`lib/forumer_core/include/forumer_core/forums.h`):

| | |
|---|---|
| Forum id | first 8 bytes of BLAKE2b(key), hex - names the forum on this device and in its posts |
| Content topic | `/forumer/3/pf-<id>/proto` - its own topic, so nothing on the public one changes |
| On the wire | every message on the topic (posts and digests) is sealed with XChaCha20-Poly1305 under a key derived from the forum key, the forum id bound in |
| On disk | its posts are stored sealed under a second derived key: `posts.sqlite3` never holds a private forum's text, and while the account is locked nothing on the device can read it |
| Membership | the key, kept in the account's encrypted `state.enc`; the view shows a forum's posts only while an account that is in it is unlocked |

Inside the seal a post is an ordinary signed post whose `forum` field is the forum id, so personas, aliases, anonymous posting, proof-of-work and flood limits work unchanged. A post is accepted only on its own forum's topic: a member can't move a private post into the public forum, or between forums, by sending it elsewhere.

**History.** Digests repair the last 48 hours inside each forum, exactly as in public. Older posts come from the network's store nodes, which keep the forum's sealed messages like any other (Forumer asks for up to a month, as for the public forum); after joining, Forumer asks them for each forum once the public archive is done. The week-by-week history walk is public-only, so a forum older than what the store nodes kept shows what its members still re-send within 48 hours.

**What it does not do.** Anyone with the link can read and post, and can pass the link on; there is no admin and no way to remove a member. If a link leaks, make a new forum and share the new link. Members can recognise a persona you also use in public - post anonymously or rotate if that matters. The topic name and message timing are visible on the network, as for any Waku traffic. Memberships live in the account's state on this device: restoring an account from its recovery phrase on another device brings back its personas, not its forums - ask for the links again.

### Images

Pictures go through **Logos Storage**; posts only carry references to them (`lib/forumer_core/include/forumer_core/media.h`, `src/image_prep.cpp`).

| Step | What happens |
|---|---|
| Attach | The picture is decoded and written out again - JPEG, or PNG when it has transparency - at most 2048 px on its longest side and 5 MB. Only pixels survive: EXIF (GPS, camera, dates), comments and colour profiles stay behind. JPEG, PNG and WebP are accepted. |
| Seal | Encrypted with XChaCha20-Poly1305 under a key derived from the picture's own SHA-256 (in a private forum, also from the forum key). Storage nodes and the DHT see only ciphertext. |
| Upload | One at a time, in the background, as soon as the storage node runs (it starts in the background shortly after unlocking, and takes one to two minutes). The file is uploaded under a fixed name, so its manifest says nothing about it. |
| Post | Signed only once every picture has a CID. Each reference - `{cid, mime, size, sha256}` - is inside the signature (this field has existed since 0.2.2, so older versions still verify the post and show its text). |
| Preview | Right after the post, the author's app sends a **preview** of each picture (JPEG, at most 96 KB, up to 1024 px) on the forum's topic, in up to three `mprev` pieces. It is sealed with a key derived from the full picture's signed hash (and the forum key in a private forum), and **signed with the post's own key** together with the post id and the picture's index - nobody else can attach a preview to a post. Receivers check the signature and keep it (sealed) next to the post, so **a thread shows its pictures the moment it opens, with no network contact**. Store nodes keep the pieces too; someone who missed them asks (`mask`) and any holder sends them again. |
| Read | Opening a thread shows each preview at once and, with Settings → images → *load full images* (default), fetches the full picture from Storage in the background - otherwise on a click. The manifest's size is checked first, then the file is downloaded, decrypted and compared with the signed hash, size and type; anything else is refused, never shown. Pictures reach the view in memory, never written to disk in clear (a video is the exception: see [Video](#video)). A download that stops moving for a minute is restarted once. |
| Find the holder | Storage's own lookup (its DHT) takes a minute or more from a home connection, so Forumer also asks the forum: on click it sends `{"t":"mask","cid":…}` on the post's topic (sealed in a private forum), and a peer whose storage node holds the picture answers `{"t":"mhere","cid":…,"peer":…,"addrs":[…]}` after a short random delay (staying quiet if someone else answered first). The asker dials that node directly and asks it for the manifest. A peer answers only for pictures it uploaded (already announced on the DHT anyway) or, with re-hosting on, pictures it fetched; at most three holders are dialled per picture, and only ip4/ip6/dns addresses are accepted. |
| Re-host | By default a picture you opened stays in your storage node and is offered to others, so it stays reachable while its author is offline. Settings → images → *just view* turns this off. |

**Limits.** Fetches can be slow - a minute or more without a holder hint - because Storage first has to find who holds the file; a holder answers hints only while its storage node runs. Previews avoid all of this: they arrive with the post. A node behind a home router may be unreachable for others until it has settled, and fetching across two different home networks is still untested. Whoever serves you a picture can see your storage node's address, and while re-hosting is on, so can whoever fetches from you. In the public forum, someone who already has a given picture can tell whether a stored blob is that picture (the key comes from the picture); in a private forum the forum key prevents that.

### Video

A post can carry one video instead of pictures. It takes the same route as a picture (`lib/forumer_core/include/forumer_core/media.h`, `src/forumer_backend.cpp`), with these differences.

| Step | What happens |
|---|---|
| Attach | MP4 or WebM, recognised by the file's own header and not its name, at most 25 MB. It is not re-encoded, so anything inside the file (location, device, time) travels with it. One video per post, never together with pictures. |
| Seal and post | As for a picture: encrypted (with the forum key in a private forum), uploaded to Storage, and the signed post carries `{cid, mime, size, sha256}`. |
| Preview | None. The card shows a play symbol, the type and the size. |
| Read | Never fetched on its own, only when you click the card. The file is downloaded, decrypted and compared with the signed hash, size and type, then written to `media/play/` in the app's data folder (owner-only permissions) so the system player can open it. **open video**, or a click on the play symbol, hands it to the player. The folder is emptied at the next launch. |
| Older versions | Show "an attachment this version can't show". The post text is unaffected. |

**Limits.** Fetching a video between two instances has not been shown to work: a 16 MB video stalled at 0% twice on the second instance, where a small picture in the same setup took about five seconds. The 25 MB limit is a design limit, not a measured one, and the one-minute stall limit was tuned for pictures. A decrypted copy stays on disk until the next launch. Whoever serves you a video can see your storage node's address, as with a picture. A video does not play inside Basecamp.


### Which network

| Network | What it is | Default |
|---|---|---|
| `logos.dev` | Logos devnet, open to anyone | ✅ |
| `logos.test` | Official testnet, with RLN rate limiting. Delivery gets the node a free RLN membership by itself the first time, which can take 15 minutes; posts are sent once it is active. Not available on Windows | |

Choose in **Settings → choose network** (takes effect after quitting and reopening Basecamp itself, because its apps share one Delivery node; saved in the instance's data folder as `network`). For testing, `FORUMER_NETWORK=logos.test` overrides it. The two are separate networks: you only see people on the same one. Settings → network shows the one in use.

`delivery_module` runs one node for every app in a Basecamp instance. If another app created that node first, Forumer joins it as it is, with the network that app chose, while Settings → network still shows Forumer's own choice.

### Messages on the wire

Every message is a small JSON object (`lib/forumer_core/include/forumer_core/sync.h`); in a private forum it is sealed first:

```json
{"v":1, "t":"post",   "env":"<signed envelope>"}
{"v":1, "t":"digest", "since":<ms>, "have":["<16-hex short id>", "..."], "oldest":<ms>}
{"v":1, "t":"range",  "since":<ms>, "until":<ms>, "have":["<16-hex short id>", "..."]}
{"v":1, "t":"mask",   "cid":"<storage id>"}
{"v":1, "t":"mhere",  "cid":"<storage id>", "peer":"<storage peer id>", "addrs":["..."]}
{"v":1, "t":"mprev",  "post":"<id>", "i":<image>, "k":<part>, "n":<parts>, "sig":"…", "data":"…"}
```

| Type | Purpose |
|---|---|
| `post` | One signed topic or reply ([§6](#6-posts-and-threads)) |
| `digest` | The posts the sender holds in the last 48 hours ([Digests](#digests-filling-gaps-without-a-server)) |
| `range` | A history request for an older window ([History](#history-everything-older)) |
| `mask` / `mhere` | Who holds an image ([Images](#images)) |
| `mprev` | A piece of an image preview ([Images](#images)) |

Messages are at most 24 KB (preview pieces 64 KB). A message of a newer wire version, or one that isn't Forumer's, is ignored.

### Outbox: sending your own posts

1. The post is signed and written to the outbox **before** anything touches the network.
2. It is sent and shows **sending…**.
3. When `delivery_module` confirms it, or a peer's digest lists it, it turns **live**.
4. If sending fails, it is retried automatically with growing delays (15 s, doubling, up to 5 min). You can also retry by hand from **Missed**. Retries survive restarts and run while the account that wrote the post is unlocked.

### Digests: filling gaps without a server

A digest says: *"these are the posts I hold since time X"*. Every peer that holds a post in that window that is **not** listed sends it again. So a post someone missed — because they were offline, had only just joined, or the network dropped it — comes back as long as **anyone** who has it is online. The author doesn't need to be.

| When a digest is sent | |
|---|---|
| After joining | at 15 s and 60 s |
| Periodically | every 3 minutes (± 30 s jitter, so peers don't sync in lock-step) |
| On demand | *Catch up* in the Missed tab |
| Prompted | when a peer's digest lists something we lack (at most every 30 s) |

Digests cover the last **48 hours** and list at most 512 ids (64-bit short ids). One peer answers at most 64 posts per digest, after a random 0.5–2.5 s delay. A post someone else re-sent in the last 30 s is skipped, so a room full of peers doesn't all answer at once.

### History from the network's store nodes

Logos Delivery's fleet nodes keep recent messages (the store protocol). A few seconds after joining, Forumer asks them for the forum topic's messages of the last 30 days (the last day, where a node caps the range at 24 h), 100 per page and up to 20 pages per node, node by node until one answers with messages:

| | |
|---|---|
| Query | `storeQuery` (async) with `contentTopics: ["/forumer/3/public/proto"]` and the autosharded `pubsubTopic` (`/waku/2/rs/3/4` on logos.dev) |
| Nodes | the six logos.dev entry nodes (`delivery-0{1,2}.<dc>.logos.dev.status.im`); `FORUMER_STORE_PEERS` (comma-separated multiaddrs) overrides, `FORUMER_NO_STORE=1` skips |
| What is taken | posts and image previews only — old digests and range requests in the archive are ignored, so a newcomer never answers requests settled days ago |
| Trust | every post is checked like a live one (signature, proof-of-work, flood limits): a store node can withhold posts but not forge or alter them |

This is what lets a fresh install see the forum when nobody else is online. **Missed → history → network archive** shows what came from where.

### History: everything older

Each live digest also says `"oldest": <ms>` — the sender's oldest post — so a newcomer learns how far back the forum goes. It then walks back from the digest window one **week** at a time with a **range request**:

```json
{"v":1, "t":"range", "since":<ms>, "until":<ms>, "have":["<short id>", "..."]}
```

"These are the posts I hold dated in [since, until)": peers send the rest, capped at 64 each. While a round still brings many new posts the same window is asked again; then the walk moves a week further back. A window where we already hold more than 400 posts is halved (down to one hour) so the request can list them all. Progress is saved (`history_floor`), and after an absence longer than 48 hours the walk restarts from the top, so the gap is filled too — windows already held complete in one round. **Missed → history** shows the progress and has *load older* (four more weeks, even past what peers advertised).

Peers answer one range request every 3 s at most, covering at most two weeks at a time, and every answer draws on the re-send budget — a stream of requests can't turn a peer into a firehose. Posts arriving in answer to our own request skip the new-key budget, so history doesn't trickle in at the anti-flood rate.

---

## 8. Flood control

There is no server to throttle anyone, so every peer applies the same rules to what it accepts, and every client applies them to what it sends.

| Layer | Rule |
|---|---|
| Proof-of-work | Every post pays CPU time: 16 bits signed, 20 bits anonymous. |
| Per persona (checked by every peer) | At most **10 topics** and **60 replies** per hour, counted on the posts' own timestamps, so catching up after a day offline doesn't look like a flood. |
| Per persona, by arrival | Timestamps are the author's to choose, so the hourly limit alone let one key back-date hundreds of posts into past hours. Live posts are also counted by when **they reach us**: at most twice the hourly limit (20 topics, 120 replies) per hour of arrival. More are deferred, not lost: peers offer them again with later digests. |
| Per persona, history | Posts that arrive in bulk from history walks and store nodes skip the arrival limit (or history would trickle in) and are held to **40 topics / 240 replies** per key in any 24 h of author time instead. |
| Per account (checked by the sender) | The same hourly and daily limits across *all* of an account's personas, including anonymous ones, so rotating doesn't lift them. The composer shows *"7 of 10 topics left this hour"* and disables posting at the limit. |
| Brand-new keys | Posts from keys never seen before draw from a shared budget (60 per minute, bursts of 120). Posts with at least **18 bits** of work first use a lane of their own (30 per minute), so a stream of cheap fresh keys can't crowd them out; Forumer mines a key's first post at 18 bits, and anonymous posts carry 20. A post that finds the budget empty isn't lost: the next digest offers it again. |
| Re-sends | Answers to digests are capped (240 per minute), so digests can't turn a peer into an amplifier. |
| Sizes | 16 KB per post, 24 KB per network message. |

On `logos.test`, Delivery attaches a Rate-Limiting Nullifier (RLN) proof to every message and limits a node to 600 messages per 10 minutes. Nodes there do not check incoming proofs yet, so Forumer keeps its own limits. RLN could later replace the new-key budget with a per-member cryptographic limit.

Proof-of-work hashes the whole post on every try, so a long post costs more to mine (a 10 KB anonymous post takes seconds). Mining, like unlocking (Argon2id, 256 MiB), runs on a worker thread, so sync carries on meanwhile; the composer shows *signing…*. Changing the work to a fixed-size hash would make it cheaper for long posts, but every peer would have to upgrade at once, so it waits for a format version change.

---

## 9. Threat model

**Protects against**

| Threat | Protection |
|---|---|
| Linking someone's posts together | Rotation and anonymous posting; persona keys are independent |
| Linking personas to a real person through the app | No server, no email or phone, master key never published |
| Forged or altered posts | Ed25519 signature on every post, checked before storing |
| Censorship by one operator | No server; peer-to-peer relay; any peer holding a post can restore it for others |
| A stolen, switched-off device | Master key encrypted with an Argon2id-derived key |
| Cheap spam | Proof-of-work, hourly limits, new-key budget |

**Does not protect against**

| Limitation | Notes |
|---|---|
| Network-level metadata | All personas of one device publish from the same node; an observer of the network can correlate timing and IP. |
| Writing style | Rotation doesn't change how someone writes. |
| Links you click | Opening a link in a post visits that site from your own connection. Images and HTML in posts are never loaded, so merely reading a post contacts no one. |
| A compromised device while unlocked | Malware can read the unlocked key. |
| Deleting posts | Nothing published peer to peer can be reliably deleted, so Forumer doesn't offer delete. |
| Fetching an image | The node that serves a picture sees your storage node's address; images are fetched only when you click, and re-hosting can be turned off. |
| A leaked invite link | Whoever has a private forum's link can read it - including everything the store nodes kept - and post. Links can't be revoked; replace the forum instead. |
| Honest clocks | `ts` is set by the author; ordering is best-effort (future dates are capped). |

---

## 10. Design decisions and findings

| Decision | Why |
|---|---|
| **Plain relay, not reliable channels (SDS)** | SDS's causal ordering held back later messages until earlier ones arrived. The re-sent copy of a lost post was itself held back as "missing dependencies", so one lost post blocked repair. Digests over plain relay repair gaps reliably. The reliable-channel code path is kept behind a switch (`useChannels`). |
| **Digest repair instead of store queries** | It works with no store node and no server: any peer holding a post can restore it. |
| **History over Delivery, not Logos Storage (for now)** | We built a Storage probe (Settings → storage; a developer tool, shown only when Forumer starts with `FORUMER_DEV=1`, since the share code it makes carries this machine's addresses) and tested sharing a file between two instances with storage_module v2.1.2. Findings: (1) a node behind a home router reports *NotReachable* and never announces what it holds; (2) fetching a file's manifest only asks the DHT for providers, so even a peer we dialled directly can't be fetched from ("Failed to fetch manifest … after 10 attempts"); (3) the module's own download gives up on the manifest after 3 s. So files shared from home laptops can't be found by others. Retested on storage_module v3.0.0 (UPnP, relays, hole punching): the node takes ~2 min to start and its reachability goes *Unknown* → *NotReachable* on a home network, but sharing now **works** once both nodes have settled — two instances fetched each other's test file, in both directions, in 73–83 s (an attempt in the first minutes timed out). So Storage is usable, but slow to find content. History keeps travelling as posts over Delivery (seconds, crosses home routers); Storage is the path for media and history snapshots. |
| **Local SQLite, not Logos SQL** | The post log is per-device and private (while an account is unlocked it also holds that account's outbox, in memory). Logos SQL runs as a blockchain zone, and the blockchain module is out of scope for LP-0026. |
| **Own keys instead of `keystore_signer`** | Forumer needs keys derived from one master key and the ability to verify, not only sign. |
| **One topic for all domains** | No per-domain duplication, and the network doesn't learn what anyone reads. |
| **Two-level threads** | Deep nesting becomes unreadable; a second level gives every sub-conversation one clear start. |
| **Author-time hourly limits** | Counting arrival time would punish peers for catching up. |
| **One data folder per instance** | `LOGOS_USER_DIR` keeps accounts, posts and network identity separate per Basecamp instance. |

---

### Security review fixes (0.2.3)

All 18 findings from the code review of 0.2.2 are fixed in 0.2.3:

| Area | Fix |
|---|---|
| Anonymous posts | A fresh one-time key per anonymous post, never reused, including after a restore. |
| Restore | Restoring an account can't clash with or overwrite another account's data, and the app says what was restored. |
| Your own posts | The outbox and "my posts" list are encrypted on disk and kept per account, so the file no longer links posts to an account. Files are created owner-only. |
| Flood control | Proof-of-work and hourly limits per persona and per account, a limit on what is accepted from the network, and a quota counter in the composer. |
| Markdown | Post text goes through a sanitiser; HTML and remote images in posts are never loaded. |
| Long threads | Threads page in, instead of loading everything at once. |
| Responsiveness | Crypto and database work run on a worker thread, not the UI thread. |

---

## 11. Repository layout

```
forumer/
├── flake.nix, metadata.json     Logos module build (logos-module-builder 0.3.2)
├── CMakeLists.txt
├── icons/icon.png               package icon, kept outside assets/ (see docs/releases/v0.3.0.md)
├── .github/workflows/
│   ├── ci.yml                   unit and view tests, module build on Linux and macOS
│   └── release.yml              .lgx packages attached to a GitHub release on a v* tag
├── src/
│   ├── forumer.rep              contract between backend and view (Qt Remote Objects)
│   ├── forumer_backend.{h,cpp}  backend: delivery, storage, timers, state for the view
│   ├── delivery_module_transport.{h,cpp}   delivery_module adapter (from the sample), store queries
│   ├── image_prep.{h,cpp}       re-encodes attached pictures, makes previews
│   ├── base64.{h,cpp}
│   └── qml/                     Main, ForumStore, screens and components, markdown.js, links.js, fonts/
├── lib/forumer_core/            reusable engine (C++20, libsodium, SQLite, nlohmann/json)
│   ├── include/forumer_core/    account_store, bytes, crypto, flood, forums, identity, media,
│   │                            mnemonic, post, post_store, sealed, sync, thread, vault
│   ├── src/
│   └── tests/                   150 unit tests
├── scripts/
│   ├── test-core.sh             build and run the unit tests
│   ├── test-markdown.mjs        Markdown sanitiser tests
│   ├── test-links.mjs           link and invite parser tests
│   └── two-instances.sh         two isolated instances for end-to-end testing
├── docs/Forumer-description.md  original design document
├── LICENSE-MIT
└── LICENSE-APACHE-v2
```

---

## 12. Testing

| Layer | What | How |
|---|---|---|
| Unit | crypto, vault, recovery phrase, personas and rotation, account store, envelope signing and verification, PoW, post log and outbox, sync rules (digests, answers, retry backoff), thread placement, flood limits, private forums (keys, sealing on the wire and at rest, memberships), images and video (sealing, type and size checks against the signed reference, private-forum keys)| `./scripts/test-core.sh` |
| View | Markdown sanitiser; link and invite parsing | `node scripts/test-markdown.mjs`, `node scripts/test-links.mjs` |
| End to end | post → received; nested replies; offline → catch-up; outbox retry; hourly limits; restore | `./scripts/two-instances.sh` (needs the live `logos.dev` network) |
| CI | GitHub Actions on every push and pull request: the `forumer_core` unit tests and the view tests, then the full module build on Linux (Ubuntu 24.04) and macOS 14 | `.github/workflows/ci.yml` |
| Release | On a `v*` tag: `forumer-<version>-<platform>.lgx` for Linux x86_64 and macOS arm64, attached to the GitHub release | `.github/workflows/release.yml` |

Backend logs are prefixed `[forumer backend]` on the host's stderr.

---

### Delivery Module Compatibility

Forumer targets **Logos Testnet v0.4**. It declares **Delivery Module ~0.4.2** and **Storage Module ^3.1.1** as runtime dependencies in `metadata.json`, and `flake.nix` builds against Delivery v0.4.2 and Storage v3.2.0. Storage 3.1.1 is accepted because Basecamp 0.4.2 bundles it; Forumer calls nothing that changed between the two. (The released 0.3.0 package declares Delivery ~0.4.0 and Storage ~3.1.0.)

**What Delivery 0.4 changes for Forumer**
- Delivery 0.4.0 depends on the RLN modules (`rln_module`, `rln_lez_module`, `membership_allocation_client_module`), on `logos.dev` too. Package Manager installs them as dependencies.
- Since 0.4.2, Delivery runs peer discovery on `libp2p_module` by default and its node does not start without it, although it lists that module only as optional. Forumer sets `pluginKadDiscovery` to `false`, so discovery runs inside Delivery and `libp2p_module` is not needed.
- `send` returns the message hash, and the send events lead with it. Forumer keys each post on whatever `send` returns and reads the first event argument, so no change was needed there.
- A send can now be refused up front (for example `NotConnected` or `RateLimited`) with no event. Forumer keeps such a post pending and retries it with backoff; other errors mark it failed, and it stays available for retry.
- The store nodes of `logos.dev` and `logos.test` were redeployed for Testnet v0.4. `storePeers()` lists the new ones; `FORUMER_STORE_PEERS` overrides them.

**Not supported**
- **Delivery 0.3.x.** The store-sync wire format of 0.4 is not compatible with it. Use Forumer 0.2.7 there.
- **The official Delivery package on Windows.** It requires RLN modules that have no Windows build ([logos-rln-module #17](https://github.com/logos-co/logos-rln-module/issues/17)). The Forumer release carries a Delivery build that installs there: see [Windows](docs/windows.md).

**If Package Manager shows DOWNGRADE** on the Delivery row, the install would replace a newer Delivery module that you already have. Do not force it. Install the release `.lgx` from [Releases](https://github.com/bristinWild/forumer/releases) instead.

**Basecamp compatibility:** Images need a Basecamp that includes the sandbox image provider ([logos-basecamp #514](https://github.com/logos-co/logos-basecamp/pull/514)), which is merged to master and on the `release/0.4.0` branch. On older builds a notice replaces the picture and the post text is unaffected. Checked on macOS arm64 with two Basecamp instances: the preview travels with the post and the full image is fetched through Logos Storage. Both instances ran on one Mac; transfer between separate networks is untested. Video does not need the image provider: it opens in your system player.


----

## 13. LP-0026 requirements

| Requirement | Status | How |
|---|---|---|
| No central server or service | ✅ | Peer-to-peer over Logos Delivery; all state on the device |
| Uses the Logos stack | ✅ | Delivery for posts, sync and history; Storage for images in posts ([Images](#images)); Chat planned |
| Accounts, topics, replies | ✅ | Several accounts; topics with domains; two-level replies |
| Reply by unique id, alias, or no id | ✅ | Persona / alias / anonymous per post |
| Privacy of one identity everywhere | ✅ | Keep / manual / auto rotation ([§5](#5-identity-and-privacy)) |
| Basecamp GUI with local build steps | ✅ | [§2](#2-quick-start) |
| Pre-built in a module catalog | ✅ | [`bristin-catalog`](https://github.com/bristinWild/bristin-catalog), built by the official release action ([§2](#2-quick-start)) |
| Usable by a non-expert | ✅ | Guided onboarding, search, clear sending / live / failed states |
| Past messages after being offline | ✅ | Store nodes (works with nobody else online), digest catch-up for 48 h, then week-by-week history back to the forum's first post ([§7](#7-network-and-sync)) |
| Failed sends kept for retry | ✅ | Persistent outbox, automatic and manual retry |
| Doesn't flood the network | ✅ | [§8](#8-flood-control) |
| Sound, reusable architecture | ✅ | `forumer_core` library, unit-tested, no UI dependencies |
| CI green | ✅ | [GitHub Actions](https://github.com/bristinWild/forumer/actions): unit tests + module build on Linux and macOS |
| README | ✅ | This document |
| "Program addresses" | n/a | Forumer deploys no on-chain programs (blockchain is out of scope for LP-0026). The content topic is listed in [§7](#7-network-and-sync). |
| Video demo | ✅ | [Demo video](https://youtu.be/Tc-MUpDcn7M) |
| FURPS self-assessment | ✅ | In the solution PR, `solutions/LP-0026.md` in logos-co/lambda-prize |
| MIT + Apache-2.0 | ✅ | `LICENSE-MIT`, `LICENSE-APACHE-v2` |

---

## 14. Roadmap

- [x] Accounts, password vault, recovery phrase, backup and restore
- [x] Personas, rotation, disclosure per post
- [x] Signed envelopes, proof-of-work, append-only post log
- [x] Topics, domains, follow, two-level replies, search
- [x] Outbox with automatic retry; offline catch-up through digests
- [x] Flood control and quota counter
- [x] Redesigned interface (night-city theme, light/dark)
- [x] Replies to you: unread badge, list, in-thread highlight, notice
- [x] Markdown formatting with toolbar and preview; user text never rendered as HTML
- [x] Shareable `basecamp://` links to threads and domains
- [x] Private forums with invite links (sealed on the wire and at rest)
- [x] Images in posts through Logos Storage (re-encoded, encrypted, click to load, re-hosting)
- [ ] Private messages between personas
- [ ] Mute a persona / hide a post
- [x] CI (unit tests + module build on Linux and macOS)
- [x] Module catalog ([`bristin-catalog`](https://github.com/bristinWild/bristin-catalog))
- [x] Video demo, FURPS self-assessment
- [x] Full history for newcomers (week-by-week range requests over Delivery)
- [x] History from the network's store nodes, with nobody else online
- [x] 0.3 module stack (builder 0.3.2); network choice logos.dev / logos.test
- [x] Testnet v0.4 stack: delivery v0.4.2, storage v3.2.0
- [x] Re-test on Basecamp 0.4.2 (macOS, two instances: topic, reply, picture)
- [x] Storage file sharing between two nodes on storage v3 (both directions, 73–83 s per fetch)
- [ ] Storage between two different home networks
- [x] Video in posts (MP4 and WebM up to 25 MB, opened in the system player)
- [ ] Play video inside Basecamp
- Later: history snapshots through Logos Storage

---

## 15. Credits and license

- Forked from [jzaki/forum-sample-app](https://github.com/jzaki/forum-sample-app) (MIT / Apache-2.0).
- Built on the [Logos](https://logos.co) stack. Fonts: Chakra Petch and Share Tech Mono (SIL Open Font License 1.1, `src/qml/fonts/OFL-*.txt`).

Dual-licensed under the **MIT License** and the **Apache License 2.0**, at your option.

> This is an independent community project. It has not been built for, on behalf of, or as part of the work of Logos or the Institute of Free Technology, and has not been reviewed, audited, approved or endorsed by them. The project is the sole responsibility of its contributor(s).