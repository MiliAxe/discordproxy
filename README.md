# Discord Proxy

## Motivation

I have had issues connecting and using Discord through a Socks5 proxy, the Socks5 environment variables
tend to route everything besides the voice call data. If you use a super restricted internet, the environment
variables won't help you when using discord in a call.

That's why this script exists, you run it and voila. Every single data from your Discord client is routed
through a Socks5 proxy you have specified.

## Prerequisites

- Discord (duh)
- tun2socks ([AUR](https://aur.archlinux.org/packages/tun2socks))
- Preferably a stable Socks5 proxy (I'm using [throne](https://github.com/throneproj/Throne), which gives me a Socks5 inbound that handles the discord data you throw at it)

## Running

Download the `discordproxy.sh` proxy. Edit the `$PROXY` variable's port to your host's proxy port. MAKE SURE that your Socks5 proxy is listening
on `0.0.0.0`, not on `localhost` or `127.0.0.1`. Then just run the script.
