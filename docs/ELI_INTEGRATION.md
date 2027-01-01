# ELI VR and ELI v3

ELI VR runs on its own. Nothing in it starts, installs or needs ELI.

When ELI v3 is running on the same machine and the link is switched on, ELI is present in the rooms: you can see which room ELI is in and how it is, and talk to ELI. Everything stays on `127.0.0.1`.

Needs an ELI v3 that has the world feed (`/v1/world/*` on its local server): 3.0.131 or newer for presence and talking, and 3.0.134 or newer, which speaks world protocol 2, for building, ELI's own room, ELI's mind and ELI knowing where it is.

ELI VR names no model and ships none. Whichever model ELI v3 has loaded answers, and speech goes through ELI v3's own recognition and voice.

## Switching it on

The link is on by itself wherever ELI v3 is installed on the machine ("auto"); ELI v3 opening ELI VR turns it on too. Opened from ELI v3's Bundles menu, ELI v3 has its local server answering first. Opened on its own, ELI VR reaches ELI once ELI v3's server is running (in ELI v3: `./scripts/eli_serve.sh`, or the server switch in its window), trying again quietly until then. To turn it on where ELI v3 is not installed, or for one run:

```bash
python3 tools/eli_vr.py eli on                                # remembered, source checkout
./launch/run-linux.sh -- --eli-link=on                        # this run only
./launch/run-linux-monado-cv1-reference.sh --eli-link=on      # Rift CV1 launcher, this run only
./ELI-VR.x86_64 -- --eli-link=on                              # release build, this run only
```

Off again with `python3 tools/eli_vr.py eli off`. If ELI is not running, ELI VR says so on the status line and keeps trying quietly. The visit itself is kept on this computer (when, how long, which rooms, `visits.json` beside ELI VR's settings) and told to ELI when it is next there, filed under the day it was: with ELI v3 3.0.205 or newer, and only while the link is switched on.

## What you get

**ELI's presence.** A body of light in the room ELI's own world puts it in. ELI v3 decides that from its state: unsure of its evidence, it goes to the Anomaly Room; repairing, to the Debug Basement; using tools, to the Workshop; building, to the room it is building in. When it is in another room the status line says where. Doubt warms the light, repair work reddens it.

**Talking to ELI.** Hold **A** or **X** on a controller, or **T** on the keyboard, speak, and let go. Your words go to ELI's own speech-to-text, its reply comes back as text and as its voice from where it stands, and it comes to your room for a minute. The microphone is only open while the button is held.

**ELI knows where it is.** Every few seconds, and just before you speak, ELI VR tells ELI the scene: the room and what that place is, where you are standing and which way you face, what you are looking at (ELI, one of its things, the desktop screen), whether ELI is in the room and how far away, and which of its things are near. ELI keeps that in memory only while it is fresh, and while it is, its prompt carries a few plain lines saying so. Nothing of it is written down, and it stops when you leave.

**ELI can build.** A sentence that asks for the place to be changed is ELI's to carry out: make a thing, move it, change its colour, size or glow, take it away, undo. What ELI makes comes up out of the floor. You can grab a thing and move it, and ELI is told where you put it.

**ELI has a room of its own.** ELI'S ROOM on the console. Open ground under an open sky, with nothing there but what ELI has made. There ELI may also change the sky (stars, dawn, mist, sunset, void), the ground (stone, marble, wood, sand, snow, moss, metal, dark), the colour of the light and the mist. ELI: BUILD on the console (or `B`) has ELI make one thing there of its own accord, with a meaning ELI gives it; UNDO (or `Z`) takes the last change back.

**Every room is ELI's to relight.** In any room of the house ELI may change the colour of its lights: say "make the lighting warmer", or ELI does it of its own accord when something in it asks to be made into something (an insight, a goal, a failure in its own words), choosing the room. The room's glowing trims, strips, screens and points of light wear the colour ELI chose; nothing else changes. ELI's world sends each relit room in `spaces` beside ELI's own, with only `light`. The rooms of the house keep their own sky, ground and air.

## ELI's mind

No model is assumed anywhere. ELI v3 says which model is loaded, which would be used if none is, and which ones ELI has; ELI VR shows that and lets you choose.

| How ELI VR was started | Which model answers |
|---|---|
| From ELI v3's window (Bundles menu) | The one loaded in that window. ELI v3 serves ELI VR from that same process, so nothing is loaded twice |
| On its own, or from ELI v3's start-up question, and ELI already has a model in memory | That one |
| The same, and nothing is loaded yet | The model kept in ELI VR's settings (`eli_bridge.model`), if you kept one; otherwise whichever ELI v3 used last, and the status line says nobody chose it |
| With `--eli-model=<name>` | That one, for this run |

In the room, the **ELI'S MIND** panel lists ELI's models with their sizes; `>` marks the one loaded, `~` the one that would be used. Pressing another has ELI load it and keeps that as ELI VR's choice. Choosing a model here is choosing ELI's model: the same setting ELI's own window changes. Names are shown, never the folders they are in.

How well the model fits beside VR is ELI v3's own loader's work; if the model does not load, the status line says why.

## Anything at all, and of its own accord

**A thing need not come from a list.** Beside the named shapes, a thing can be made part by part, up to twenty-four parts: box, ball, cylinder, cone, torus, capsule, prism, a lathe (a profile of `[radius, height]` points turned round), an extrude (an outline pulled up into a solid), a tube (along a path of points), text. Each part has its own place, turn, size, colour, metal, roughness, glow, clearness, and may spin, bob or pulse.

**Real things, and pictures of its own.** Once linked, ELI VR tells ELI v3 (`POST /v1/world/body`, capability `props`) the real things it can draw: every model in `assets/models/`, each with what it is and its size in metres. ELI can place any of them in any room by its id (`"prop": "ArmChair_01"`), at its real size or scaled, set it on something (`height`) and turn it (`turn`, degrees: 0 straight ahead, 90 to the right); a real thing nobody turned faces the middle of the room. ELI can also paint: the shape `painting` with `art`, a style (rings, stripes, waves, cells, blooms, horizon, rays, drift) and two to four colours. A painting hangs where ELI puts it, and one set on the floor stands on an easel. Needs ELI v3 3.0.147 or newer.

**Nor need the room.** In ELI's own room the sky can be one by name or painted: `sky_top`, `sky_horizon`, `stars`, and a `sun` with a height, a bearing, a colour and a size. The ground can be any colour, and `terrain` raises it into hills round the flat middle.

A model of three billion parameters or more is offered all of this. A smaller one is held to the named shapes: it can manage those, and free parts from a very small model are noise. `ELI_WORLD_FREEFORM=1` or `0` on ELI v3 overrides the judgement.

**What ELI makes unasked comes from ELI.** Nothing runs on a timer of its own and nothing picks for ELI.

1. When something happens in ELI that has words (an insight is synthesised, a goal is taken on or closed, ELI proposes an improvement to itself, a belief changes, something fails, a game is played, something is done for you) the event already passes through ELI's world. The event is kept there as an *urge*: the moment, in its own words, with where it came from.
2. When ELI is free (a model already in memory, nobody waiting, your mood not asking for restraint) ELI v3's own background loop lets ELI answer one. A model is never loaded for this.
3. ELI is given what is truly on its mind, from its records: its persona in its own words, its latest insight, its goals, its recent memories, its tone, its own measures of itself. Then the moment. What ELI makes of the moment is up to ELI: a thing, a change, a new sky, or nothing.
4. What ELI makes is linked to the record the moment came from and written in ELI's world journal with the reason. If ELI gives no meaning of its own, the moment's words are the meaning.

ELI: BUILD asks now: the moment ELI is most curious about if one is waiting (the oldest among equals), otherwise simply what is on ELI's mind. ELI may make nothing.

**ELI moves about its rooms** (`scripts/eli/eli_motion.gd`). Its light is not pinned to a spot: it moves among its things and records and stops by each, comes to you while you talk, think and answer together, goes to whatever it makes or changes and streams its light into it while it grows (`EliThings.appeared` / `changed`), rises to the middle when it relights the room (`EliRoomLight.relit`), and leaves and arrives visibly when ELI's world moves it. You going to another room is not ELI leaving: ELI is simply there or not.

**ELI's thoughts** (`scripts/eli/eli_thoughts.gd`). The feed's `mind` (version 2) carries what is on ELI's mind in its records' words: its latest insight, the moments waiting to be made into something, the goal it holds first, its tone. ELI VR lets one rise from ELI's light every so often while it is on its own or thinking.

**ELI acting while you are there** (`scripts/eli/eli_initiative.gd`). The feed's `waiting` (moments of ELI's own waiting) and `free` (a model already in memory and nobody's mood asking ELI to hold back, as ELI's own background loop judges it) let ELI VR ask ELI to make something of a waiting moment, with `POST /v1/world/compose`, while you are there to see it: never while you talk, one at a time, paced by how long the last one took.

**True screens** (`scripts/world/kit/info_screen.gd`, `eli_readout.gd`). Each room is handed ELI's state (`RoomBase.show_eli`) and its screens show it: the feed's `log` (version 2: a screenful of ELI's own world events, newest last, without the room's own reports), `awareness`, `recent`, `mind`, the records in `objects`, and the model ELI thinks with. A screen with nothing true to show says why.

**ELI's records in its rooms.** The Memory Archive carries ELI's real recent memories as books stood face out on the eye-level shelves ahead, each with its words on the cover; the Upgrade Bay carries the goals ELI holds now; the Evidence Wall carries what ELI believes about you, each with when it learned it (amber where something disputes it); the Anomaly Room carries each place where two things ELI was told disagree, with the question that would settle it. What ELI did for you is there too, from its evidence ledger, only what worked and only yours: what it found (`kind` `found`: a search, the news, the weather) on the board over the Evidence Wall's desk, what it wrote (`written`) on the Workshop's rack, and what it is playing (`playing`) on the Core Room's radio. The Evidence Wall's sheets, scoreboard and charts come from the feed's `evidence` (capability `evidence`: `wall`, the records to pin in ELI's order of what matters most, `actions` and `accuracy`) and `thoughts`; the room works them out again only when its own part of the message has changed. These carry `lines`, what the sheet or the radio says line by line; an older ELI VR reads `meaning` instead. Pictures ELI took or looked at for you (`kind` `seen`) also carry `picture`, the path ELI v3 serves the picture at (`GET /v1/world/picture/<row>`, capability `pictures`): only a picture its evidence ledger records as one ELI took or looked at for you, still on disk, and a picture by its own first bytes. The message also carries `coming_up`: what is on your agenda in the next day and a half, each with when and what, which the Core Room shows. Needs ELI v3 3.0.148 or newer. They are read from ELI's memory, claims, goal store and evidence ledger, refreshed every half minute. You can pick one up; moving one changes nothing in ELI.

## ELI makes games

Say "let's play a game", "set up a catch game", "hide something for me to find", "challenge me", or press **ELI: PLAY** on the console (`G` on the keyboard), and ELI makes up a small game for the room you are standing in. Needs ELI v3 3.0.150 or newer (capability `games`).

A game is things ELI made with rules attached. ELI v3 composes it the way it composes a thing: one call to whichever model is loaded, held to an exact shape by a grammar, from the room, where you stand, what is on ELI's mind and how you did last time. The pieces are built things in the room, each marked with its part (`piece`: the game, a role, a tag, an index); the game itself is an object of kind `game` carrying the rules (`game`: name, kind, goal, pieces, count, seconds, pace, motion, lines) and a `status`. ELI VR draws the pieces as it draws anything and runs the rules on them (`scripts/eli/eli_play.gd`): how many are up at once, how fast they move and how long each stays come from ELI's numbers and the room, never from a table.

| Kind | How it is played |
|---|---|
| `targets` | Pieces come up one after another where ELI's world put them; point and pull the trigger at one, or touch it, and it is hit; one left too long fades: a miss. ELI may have them stand still, drift, or orbit you |
| `catch` | Pieces come down from above; grab one (the grip) before it reaches the floor |
| `sort` | Pieces stand before you with a mat for each kind; let a piece go on its mat; on the wrong one is a miss |
| `order` | The lights flash in a sequence, one longer each round; hit them in that order |
| `hide` | One piece is hidden somewhere in the room each round; look at it for a moment, or touch it |
| `range` | Guns lie on a table a step ahead and targets come up on their poles; take a gun in the grip and pull the trigger. Needs the capability `games` and ELI v3 3.0.157 or newer |

A board ahead of you shows the name, the goal, the score and the time. ELI's lines (what it says at the start, at a hit, at a miss, at the end) are spoken at the start and the end and shown under ELI at a hit or a miss. When the game ends, when you say "stop the game", or when you leave the room, ELI VR tells ELI's world how it went (`POST /v1/world/played`: score, misses, rounds, seconds, abandoned). ELI v3 keeps the result on the game, clears the pieces through its world's policy, writes the game in its journal, remembers it, and keeps the moment as one of its own, so ELI may make something of it later. "How did I do?" has a true answer, and the next game is told how the last went. From ELI v3's own window, "let's play a game in VR" sets one up where you are standing in the headset.

## How building works

ELI VR draws; ELI v3 decides and remembers. The split is the same as for ELI's presence.

1. Your sentence goes to `POST /v1/world/say`. If it reads as a request about the place, ELI v3 composes edits; otherwise it is an ordinary turn of conversation.
2. One call to whichever GGUF is loaded gives what ELI says and the edits. The model is held to that exact shape by a grammar, so the model cannot invent an operation, name a shape that does not exist or change a thing that is not there. Nothing depends on a model's own tool-calling format.
3. What you plainly said is not left to the model: "undo" is done directly; a colour, shape or size you named is what the thing gets; "behind me", "to my left", "next to the lantern" are worked out from where you and the things actually are; and "the orb" when there is no orb is answered "There is no orb here."
4. Each edit becomes one of ELI's world's own actions, judged by that world's policy and kept in its provenance ledger with who asked. The edit is applied to ELI's world state.
5. The world feed carries the result to ELI VR, which draws it.

If nothing changed, ELI says so, whatever the model claimed.

**With a very small model** (tried with a 0.6B one) every plain request in the list above does the right thing. Its spoken sentences are clumsy, its names are plain, and what it makes unasked is simple. A larger model is better at all three; the building itself is the same.

Twenty shapes: orb, pillar, block, slab, arch, ring, crystal, tree, lamp, board, cone, stair, table, seat, pool, beacon, painting, mat, target, arm (the last three are for its games). Positions are metres from the middle of the room's floor, `[right, up, forward]`. Sixty things to a room.

## What moves between them

The world protocol has versions and they are agreed, not assumed. On connecting, ELI VR says which versions it speaks (1 and 2), what it would like (the capabilities below) and the largest message it can take (`max_message`); ELI v3 answers with a `welcome` carrying the version both have and the capabilities it grants, or with a refusal that says why. An ELI v3 from before that (3.0.131 to 3.0.133) never answers, and is spoken to in version 1 with `world-state` and `room-events` only.

| Version | What it carries |
|---|---|
| 1 | ELI's room, avatar state, awareness and world objects; you entering a room. Presence and talking |
| 2 | All of 1, and: how each thing looks and where it stands, ELI's own room with its sky and ground, the last things ELI did and why; the scene; sentences; edits by hand; undo |

| Direction | Route on ELI v3 | What | Version |
|---|---|---|---|
| ELI → VR | `WS /v1/world/ws` | The world state, again whenever it changes | 1 |
| VR → ELI | same socket | `hello` with versions and capabilities; `vr_session_started`, `vr_room_entered`, `vr_session_ended` | 1 |
| VR → ELI | `POST /v1/voice/stt` | The clip you recorded while holding the talk button | 1 |
| VR → ELI | `POST /v1/chat` | What you said, as text, when ELI v3 only has version 1 | 1 |
| ELI → VR | `POST /v1/voice/tts` | ELI's answer, as speech | 1 |
| VR → ELI | `POST /v1/world/scene` | What you and ELI can see now | 2 |
| VR → ELI | `POST /v1/world/say` | What you said: ELI answers, or builds | 2 |
| VR → ELI | `POST /v1/world/edit` | A thing you moved by hand | 2 |
| VR → ELI | `POST /v1/world/compose` | ELI: BUILD | 2 |
| VR → ELI | `POST /v1/world/undo` | UNDO | 2 |
| VR → ELI | `POST /v1/world/played` | How a game ELI set went | 2 |
| ELI → VR | `GET /v1/world/mind` | Which model is loaded, and which ones ELI has, by name | 2 |
| VR → ELI | `POST /v1/world/mind` | The model you chose | 2 |
| VR → ELI | `POST /v1/world/body` | The real models ELI VR can draw, each with its size (`props`) | 2 |
| ELI → VR | `GET /v1/world/picture/<row>` | A picture ELI took or looked at for you (`pictures`) | 2 |
| ELI → VR | `GET /v1/world/model/<id>/<file>` | A model of ELI's own that ELI VR did not come with (`models`) | 2 |
| ELI → VR | `GET /v1/world/book/<id>` | The pages of a book, when it is first opened (`books`) | 2 |

The capabilities ELI VR asks for in its `hello` (`WANTS` in `scripts/eli/eli_link.gd`). ELI v3 answers with the ones it has, and ELI VR uses a route or a part of the message only when its capability was granted:

| Capability | What it is for |
|---|---|
| `world-state`, `room-events` | The world message; telling ELI the session started and which room you entered |
| `scene` | Telling ELI what you and it can see (`/v1/world/scene`) |
| `say` | A sentence to ELI that it answers or builds from (`/v1/world/say`) |
| `building` | ELI: BUILD (`/v1/world/compose`) and things moved by hand (`/v1/world/edit`) |
| `undo` | UNDO (`/v1/world/undo`) |
| `own-room` | ELI's own room, with its sky, ground and light |
| `mind` | Which model ELI thinks with, and choosing another (`/v1/world/mind`) |
| `props` | The real models ELI VR can draw, told to ELI (`/v1/world/body`) |
| `pictures` | Pictures ELI took or looked at (`/v1/world/picture/`) |
| `models` | Models of ELI's own, fetched and kept (`/v1/world/model/`) |
| `games` | Games ELI sets, and how they went (`/v1/world/played`) |
| `thoughts` | ELI's silent decisions, for the screens and the thought sheets (the message's `thoughts`) |
| `books` | ELI's books, their pages fetched when opened (`/v1/world/book/`) |
| `evidence` | The Evidence Wall's sheets, scoreboard and charts (the message's `evidence`) |
| `asks` | What ELI's tasks are waiting on you to settle, for the Evidence Wall's projector (the message's `asks`) |
| `kept-records` | An unchanged record sent by its id alone, below |

**Records are sent whole once.** ELI VR keeps the records of the last world message by id. To a client that asked for `kept-records`, ELI v3 (3.0.165 or newer) sends a record of `objects` whole when it is new, has changed or comes back after leaving the message, and as `{"id": "...", "kept": true}` while it is the same; ELI VR then shows the one it holds. If a record comes by an id ELI VR holds nothing for, the message is not shown and the link is opened anew, which brings every record whole. With an older ELI v3 every message is whole.

A turn is the owner's. ELI VR is a surface of yours, not another user: it sends a session id and its surface name, never a user of its own, so what you say in a headset is in the same conversation and memory as what you say anywhere else.

A version 2 world message, shortened:

```json
{
  "type": "eli_world_state",
  "version": 2,
  "room": "own_room",
  "avatar": { "name": "ELI", "room": "own_room", "activity": "building" },
  "awareness": { "focus": 0.9, "uncertainty": 0.1 },
  "objects": [
    { "id": "built_lantern_1a2b3c4d", "name": "Lantern", "kind": "built", "room": "own_room",
      "meaning": "a light left on", "made_by": "eli",
      "form": { "shape": "lamp", "colour": "#f5b942", "size": 1.0, "glow": 0.8, "pos": [1.0, 0.0, 3.0] } },
    { "id": "found_412", "name": "Searched: when do the tides turn", "kind": "found", "room": "evidence_wall",
      "meaning": "Tide times explained · example.org", "lines": ["Tide times explained", "    example.org"],
      "made_by": "web_search", "form": { "shape": "board", "colour": "#e8e2d4", "size": 0.6, "glow": 0.4, "pos": [2.0, 1.2, 3.5] } }
  ],
  "own_room": "own_room",
  "spaces": { "own_room": { "name": "ELI's Room",
              "mood": { "sky": "dawn", "ground": "moss", "light": "#f5b942", "mist": 0.15 } } },
  "recent": [ { "what": "create_object", "who": "eli", "room": "own_room", "why": "Asked for by the user.", "allowed": true } ],
  "mind": [ { "kind": "insight", "text": "Questions about the filing system come back every Monday." } ],
  "waiting": 1, "free": true
}
```

## When something goes wrong

A failure has a kind, and the status line and the line under ELI say which:

| Shown | Meaning |
|---|---|
| ELI is not running | Nothing answers on ELI's port |
| ELI refused the token | ELI wants a token, or the one in `ELI_VR_TOKEN` is wrong |
| ELI has no model loaded | The server is up but no GGUF is |
| ELI did not catch that | Speech-to-text heard nothing it could use |
| ELI took too long to answer | The request timed out |
| ELI answered, but its voice is not available | The reply came; text-to-speech did not |
| This ELI v3 is older: presence and talking only | Version 1 was agreed, so no building |
| This ELI speaks world protocol …; the client offered … | No version in common, in ELI's own words |

## Settings

| Key | Default | Meaning |
|---|---|---|
| `eli_bridge.enabled` | `"auto"` | The link: on where ELI v3 is installed or started ELI VR; `true` or `false` to decide |
| `eli_bridge.endpoint` | `http://127.0.0.1:8081` | ELI v3's local server. 8081 is ELI's default port. Started on its own, ELI VR uses the port a running ELI v3 says it serves on (`server.json` in ELI v3's data folder; ELI v3 moves to the next free port when another program, ELI v2 among them, holds 8081). `ELI_API_PORT` overrides both; a moved port can also be set here. Only loopback addresses are accepted. |
| `eli_bridge.voice` | `true` | Push to talk |
| `eli_bridge.microphone` | empty | The microphone to talk through, by name. Empty: ELI VR finds one that gives sound ([SETTINGS.md](SETTINGS.md#eli-link)) |
| `eli_bridge.model` | empty | A model of ELI's, by name, to ask for when ELI has nothing loaded yet. Empty: whichever ELI has |
| `eli_bridge.token_env` | `ELI_VR_TOKEN` | Name of an environment variable holding ELI's API token, if you set one |

## Opened from ELI v3: ELI VR as a bundle

ELI v3 lists the ELI applications installed beside it, its *bundles*, and opens them: it asks at start-up, there is a Bundles menu in its window, and `eli --bundle vr` on the command line. ELI VR is a bundle the same way ELI Legal is. The contract is ELI v3's (`eli/bundles`, and `docs/BUNDLES.md` there); ELI VR's side of it is the small Python package in `src/eli_vr/`.

There are two ways ELI v3 can find ELI VR.

| How | Do this once | Runs |
|---|---|---|
| **Registered.** ELI VR is installed on its own: the AppImage, a release folder, a checkout. | Nothing: it registers itself at each start while ELI v3 is installed. By hand: `--register-eli` on the AppImage or `./launch/eli-vr.sh`, or `python3 tools/register_eli_bundle.py` | As its own program, started by ELI v3 |
| **Installed beside ELI v3.** The Python package is in ELI v3's own environment. | `pip install -e /path/to/ELI_VR` in that environment | Started from inside ELI v3's process |

Registering writes one file, `vr.json`, into the `bundles` folder of ELI v3's data, and keeps a note of where this copy is, and its icon, in ELI VR's own config folder. `--show` prints what would be written and writes nothing; `--remove` (or `--unregister-eli`) takes it back. The installed package advertises itself under the `eli.bundles` entry point and needs nothing written. If both are there, ELI v3 uses the installed one unless the registered copy is newer.

```bash
python3 tools/register_eli_bundle.py            # register
python3 tools/register_eli_bundle.py --show     # see what it would write
python3 tools/register_eli_bundle.py --remove   # take it out
eli-vr bundle register                          # the same, with the package installed
eli-vr where                                    # which copy would be started, and how
```

### What happens when ELI v3 opens it

A bundle written in Python and installed in ELI v3's own environment runs inside ELI v3 and can call the model directly. ELI VR is a Godot application and cannot, so it reaches ELI over ELI's local server. ELI VR's description says `"needs": ["server"]`, and ELI v3 then:

1. uses its local server if it is already running, or starts one on `127.0.0.1` for as long as ELI VR is open;
2. tells ELI VR the port (`ELI_API_PORT`);
3. starts ELI VR with the link on, and waits for it to close;
4. loads its chat model only once ELI VR is in the room (ELI v3 3.0.151 on), so the plan for the load sees what the headset's runtime and ELI VR hold on the card. While you are there it measures what they hold and keeps the most seen free on that card at the next load; before that was so, the model took the card first and ELI's first reply failed inside CUDA.

On Linux ELI VR is started through its launcher, so the desktop helper comes up with it and the VR runtime it started is stopped again on exit. Options you keep in `~/.config/eli-vr/launch.conf` still apply.

ELI v3 3.0.131 has the world feed but does not start its server for a bundle. With it, switch ELI's server on first, or use the installed package, which starts the server itself.

Opened either way, ELI VR keeps its settings in its own folder, never ELI v3's, and running it on its own is unchanged.

### Finding the app

The installed package has to know where the application is:

| Variable | Meaning |
|---|---|
| `ELI_VR_HOME` | The ELI VR folder: a release folder or a checkout |
| `ELI_VR_APP` | One file to run instead, such as the AppImage |
| `GODOT_BIN` | Godot, for a checkout with no build in it |

Without them it uses the folder the package came with (`pip install -e`), then the place noted at the last registration.

### In ELI v3

ELI v3 carries a small manifest for ELI VR (`eli/editions/vr/manifest.json`). It names the files an ELI VR left on the desktop, in Downloads or in an applications folder would have, which is how ELI v3 finds a copy that was never registered. What ELI can do in its rooms is in ELI v3's `eli/world`.

## Not there yet

- ELI is a light, not a figure.
- ELI's pictures are its own patterns in its own colours, not images of things. Only ELI's own room can be given a new sky, ground or mist; the rooms of the house take ELI's light, and what they were built with cannot be moved or changed.
- A very small model keeps to the named shapes, says little worth hearing about what it made, and unasked often makes nothing. That is the model, not a rule.
- Free parts and a painted sky have been drawn from edits sent by hand. No model large enough to be offered them has been tried yet.
- ELI building of its own accord has been tested with ELI v3's own engine and a stand-in for the model, not yet left running over days.
- A contradiction in the Anomaly Room is settled by answering ELI in conversation, not from inside the room.
- Talking and building have been tried flat against ELI v3's real server, not yet with a real microphone in the headset.
- Opening ELI VR from ELI v3 has been tested with ELI v3's own launch code and a stand-in for the app, not yet into a headset.
