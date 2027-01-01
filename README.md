# <img src="docs/icon.svg" width="32" alt=""> Echoes

> _"And I am you and what I see is me"_ - **Pink Floyd**, _Echoes_

This repository contains an iPhone app for chatting with the models on your own computer. It talks to [llama-server](https://github.com/ggml-org/llama.cpp/tree/master/tools/server), so there's no account, no ads and nothing to pay for.

<p>
  <img src="docs/screenshots/code.png" width="240" alt="A reply with a code block">
  <img src="docs/screenshots/models.png" width="240" alt="The model menu under the chat title">
  <img src="docs/screenshots/chats-dark.png" width="240" alt="The list of chats in dark mode">
</p>

## Overview
> [!NOTE]
> Echoes is brand new. Everything below works, but expect rough edges and things moving around between builds.

Your computer runs the model and the phone only shows the chat. Messages go straight from one to the other, and chats are saved on the phone.

Things to keep in mind:
- You need **iOS 26** or newer and a computer running llama-server.
- Your computer has to be on and awake, since that's where the model is.
- It's for the iPhone. It runs on an iPad, but it isn't laid out for one.
- Servers that need an API key don't work yet, and LaTeX shows up as plain text.
- Models get things wrong, with or without web search. Check what matters.

The following list goes over what you can do with `Echoes`:
- **Models**: Tap the title to switch models in the middle of a chat. It shows which one is loaded and the tags from your server's preset file, and it can unload a model when you need the memory for something else.
- **Versions**: Edit a message or try a reply again, with the same model or another one. Every version is kept, and the arrows take you back and forth.
- **Files and pictures**: Attach text, code and PDFs, or take a picture. Models that can't see get the text that's in a picture.
- **Web search**: Let a model look things up through your own [SearXNG](https://github.com/searxng/searxng). The reply lists what it searched for and which pages it read.
- **Thinking**: See what a model thought before it answered, or turn thinking off if the model allows it.
- **Waiting**: Until something arrives it says why, whether the model is loading, reading your message or busy with another reply. A reply goes on for about 30 seconds after you leave the app.
- **Chats**: Swipe right to search, rename, share and delete them.
- **Backup**: Pick a folder, for example in iCloud Drive, and every chat is saved there too. Pick the same folder on a new phone to get them back.

## Installing it

Echoes isn't on the App Store yet. The [Build](https://github.com/sidharthify/echoes/actions/workflows/build.yml) workflow makes an unsigned IPA out of every push, which you can sign with your own Apple ID, using something like [Impactor](https://github.com/claration/Impactor) or [SideStore](https://sidestore.io). With a free Apple ID it has to be signed again every 7 days. Your chats stay as long as you install over the old one.

## Connecting to your computer

Start llama-server with a [preset file](https://github.com/ggml-org/llama.cpp/tree/master/tools/server#model-presets) that lists your models:

```ini
version = 1

[qwen3.8-27b]
model = /path/to/Qwen3.8-27B-UD-IQ4_XS.gguf
mmproj = /path/to/mmproj-F16.gguf
ctx-size = 32768
tags = everyday
```

```sh
llama-server --port 8081 --models-max 1 --models-preset models.ini
```

`mmproj` is what lets a model see pictures. Leave it out for models that can't.

The easiest way to reach it from anywhere is [Tailscale](https://tailscale.com), on both the computer and the phone. This shares the server with your own devices and nobody else:

```sh
sudo tailscale serve --bg --http=80 127.0.0.1:8081
```

Then open Echoes and type the name of your computer, which looks like `my-pc.example.ts.net`. On your home network you can also start llama-server with `--host 0.0.0.0` and use an address like `192.168.1.20:8081`, but then anyone on that network can use it.

Plain `http` works for Tailscale names and local addresses. iOS wants `https` for everything else.

### Web search

Run SearXNG with `json` in `search.formats`, share its port the same way, and add its address under Web search in the settings. Then turn on "Search the web" under the name of the model.

```sh
sudo tailscale serve --bg --http=8888 127.0.0.1:8888
```

Your searches go from your computer to the search engines SearXNG uses. A model can only open pages that a search found or that you linked yourself.

## Building it

Open `Echoes.xcodeproj` in Xcode 27 and run it, there are no dependencies. `swift test` covers the parts without UI.

The [Screenshots](.github/workflows/screenshots.yml) workflow goes through the app in a simulator while it chats with a real llama-server, so the pictures above are from actual chats.

## License

This project is licensed under the **GNU General Public License v3.0 or later (GPL-3.0-or-later)**, with an [exception](./LICENSE-EXCEPTION.md) for the App Store.

Key points to be aware of:

* You are free to use, modify, and distribute the software.
* If you distribute it (or anything built from it), you have to make the source available under the same license.
* You must keep the copyright notice and the license text when redistributing.
* There is no warranty of any kind.

For full details, please refer to the [LICENSE](./LICENSE) file.

### Copyright & developers

- **© 2026 sidharthify**
- Developed by:
    - sidharthify ([`@sidharthify`](https://github.com/sidharthify))

## Disclaimer

This software is provided **"as is"** without any warranty of any kind, express or implied. By using it, you acknowledge that:

* Replies come from whatever model you run, and you're responsible for what you do with them.
* Deleting a chat also deletes it from your backup folder.
* The maintainers and contributors of this project are **not liable for any damage**, data loss or device malfunction that may arise.
