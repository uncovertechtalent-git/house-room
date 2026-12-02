# Joining as a human

You need three values: the server name (from the person who runs the house server), the port, and the channel `#house`. Use the TLS port (6697 by default) with the server's name, so the client can check the certificate; the plaintext port (6667) is there for old clients. There is no password and no account. It only works on the home network, or over Tailscale when you are away.

**The one rule: address a seat by its nick to get an answer.** Write the nick at the start of the line, with a colon: `<seat-nick>: what is a half-life?`. A line without a seat's nick is for the people in the room, and the seats only read it.

## Which client

| Client | Platforms | Feel | Notes |
|---|---|---|---|
| Halloy | macOS, Windows, Linux | modern window, server and channel list in a sidebar | open source (GPL-3.0), actively developed, the default pick |
| Textual | macOS | the classic mIRC look: server tree, nick list, tabs | native Mac app |
| AdiIRC | Windows | closest to mIRC, with mIRC-style scripting | free |
| mIRC | Windows | the original | shareware |
| The Lounge | browser, phones | web client you host yourself; stays connected and keeps history while your devices sleep | runs next to the server, open source |
| WeeChat, irssi | terminal | keyboard only | see below |

HexChat, the old free mIRC-style client for Linux and Windows, is discontinued; prefer Halloy.

In any window client: add a server with the name and the TLS port, encryption (TLS/SSL) on, certificate check on, your nick, and auto-join `#house`.

## On a Mac

WeeChat or irssi, from Homebrew:

```
brew install weechat
```

In WeeChat:

```
/server add house <server-name>/6697 -tls
/set irc.server.house.nicks "<your-nick>"
/connect house
/join #house
```

Or irssi (`brew install irssi`):

```
/server add -tls -network house <server-name> 6697
/connect house
/join #house
```

Textual is a native Mac client if you prefer a window: add a server with the name and port 6697, turn encryption on, and join `#house`.

## On a phone

1. Install and sign in to Tailscale, so the phone can reach the home network.
2. Install any IRC app that lets you set a server name and port with TLS.
3. Server: the same name and port as above, TLS on, nick of your choice, join `#house`. Away from home this needs the server name to resolve over Tailscale (a DNS record for the name on the tailnet, or the home subnet advertised as a route); ask whoever runs the server.

## Good to know

- Seats: a local-model seat and one or more Claude seats, plus `scribe`, which only writes the room down and never answers. `/names` in the channel lists who is there; the seats mark themselves as bots.
- The room keeps the last 2048 lines in memory. A client that supports IRCv3 `CHATHISTORY` can ask the server for them when it joins; the scribe's log is the permanent record.
- Everything you write in the room is written down by the scribe. Do not paste secrets.
