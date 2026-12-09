# Steal a Window

A multiplayer Roblox game where players collect windows from rarity zones, carry them back to their base to earn coins, and steal windows from each other's bases.

![Steal a Window promotional thumbnail](thumbnail.png)

## Gameplay

- **Rarity zones.** Windows spawn on pads in six zones (Common, Rare, Epic, Legendary, Mythical, Eternal). Each zone has its own spawn interval, from every 3 seconds in Common to every 60 seconds in Eternal. Higher tiers cost more coins and earn more.
- **Passive income.** A window placed in your base earns its owner coins every second, from 1 coin/s for a Normal Window to 300 coins/s for the Rainbow Window. Each base holds up to 8 windows.
- **Carrying and stealing.** Players carry one window at a time, on their back and at reduced walk speed. Any window in another player's base can be stolen with a 1.5-second hold. The thief has to bring it back to their own base to keep it. If the thief dies or leaves, the window goes back to its owner.
- **Bat and base lock.** Every player spawns with a bat. Hitting a player who is carrying a stolen window knocks them back and sends the window home. Owners can step on a lock pad to block stealing from their base for 40 seconds, followed by a 15-second cooldown.
- **Game passes.** Two pass-only windows can be bought with Robux from a shop in the middle of the map. They earn the most and can't be stolen.

## How it's built

### Single-script, server-authoritative architecture

The whole game is one server `Script`, `StealAWindow.server.lua` (about 1,300 lines of Luau), placed in `ServerScriptService` of an empty Baseplate. It needs no pre-built map, models or client scripts. At startup the script generates everything it needs from code:

- **Window Town:** a central platform with six zone floors arranged in a ring. Each zone has its spawn pads and a billboard label.
- **Bases:** six player bases on a larger ring around the town. Each base has a floor, walls, eight window slots, an owner sign, a lock pad and a force-field barrier that is hidden until the base is locked.
- **Shop:** one stand per game pass, each showing a display copy of the window.
- **The bat:** a `Tool` built at runtime and given to each player when their character spawns.

All game logic runs on the server. Players interact only through `ProximityPrompt.Triggered`, `Tool.Activated` and `Touched`. There are no custom `RemoteEvent`s, so the server checks every rule itself. On-screen messages are `ScreenGui`s that the server creates in each player's `PlayerGui`.

State lives in a few plain Lua tables keyed by `Player` or window model: `windows`, `carrying` and `playerBase`. Each window is a record that moves through the states `wild → carried → placed`. A small set of functions owns every transition (`startCarrying`, `deposit`, `placeInSlot`, `dropCarried`, `destroyWindow`), so rules such as "a stolen window returns to its original slot" are enforced in one place.

### Main systems

| System | How it works |
|---|---|
| **Spawning** | One loop per zone fires on that zone's interval and fills a random free pad with a random non-pass window type for that zone. Unclaimed windows despawn after `WildLifetime` (40 s). Spawns in the top three zones are announced to every player. |
| **Economy** | A 1-second loop adds up the `Income` of every placed window per base and credits the owner's `leaderstats.Coins`. Buying a wild window deducts its `Price` when it is picked up. |
| **Carrying and stealing** | Picking up a window welds it to the player's `HumanoidRootPart` and lowers their `WalkSpeed`. A 0.15-second loop checks the carrier's position in base-local space to see when they reach their own base. A death, a character reset or the player leaving all go through `dropCarried`, which returns stolen windows to the owner (preferring the original slot) and removes bought ones. |
| **Combat** | Bat swings are handled on the server with a per-player cooldown. A hit needs the target to be within `BatRange` and in front of the attacker (dot-product test). Knockback is a short-lived `LinearVelocity` on the target. If the target is carrying a stolen window, it is returned to its owner. |
| **Base lock** | Only the owner can trigger the lock pad. While a base is locked, its windows' steal prompts are disabled and the server also refuses steals, with a cooldown afterwards. A 0.5-second loop updates the countdown label and unlocks the base when time runs out. |
| **Monetization** | `MarketplaceService:PromptGamePassPurchase` is called from the shop prompts. `PromptGamePassPurchaseFinished` grants the window right away, and `UserOwnsGamePassAsync` restores pass windows when a player joins. Pass windows are excluded from spawning and saving, and the server never lets them be stolen. |
| **Persistence** | `DataStoreService` saves each player's coins and the list of non-pass windows in their base. It saves when the player leaves, autosaves every 2 minutes, and saves in `BindToClose`. A per-player "loaded" flag stops a failed load from overwriting an existing save with an empty one. |

### Config-driven design

Gameplay tuning lives in four tables at the top of the file, so you can rebalance the game without touching any logic:

- `SETTINGS`: number of bases, walk and carry speed, wild-window lifetime, lock duration and cooldown, and bat range, cooldown and knockback.
- `AREAS`: name, color, spawn interval and pad count for each zone.
- `WINDOW_TYPES`: name, zone, color, material, income and price for each window, plus flags such as `PassOnly`, `Big` and `Rainbow`.
- `GAME_PASSES`: the Roblox game pass ID, displayed Robux price and window for each pass. Pass IDs are `0` until real passes are created, and until then the shop tells players the pass isn't set up yet.

### Testing

`TestRunner.server.lua` is a server-side integration test suite that runs inside Roblox Studio. The game script exposes its internal functions and state through `_G.StealAWindowTest`, but only when `RunService:IsStudio()` is true. The published game never creates that hook, and the test runner exits right away outside Studio.

The suite runs against real player characters and has **52 checks** in seven groups:

1. **Map:** zone and base counts, base assignment and spawn position, and the starting bat.
2. **Spawning:** each zone spawns only its own window types, pass-only windows never spawn, pads don't overfill, unclaimed windows despawn, and the Rainbow Window changes color.
3. **Collecting:** free and paid pickups, insufficient funds, one carried window at a time, deposit on entering your base, speed changes and income.
4. **Death:** a carried window is dropped, and the player respawns at their base with exactly one bat.
5. **Capacity:** a full base refuses a ninth window.
6. **Game passes:** granted once, not stealable, and left out of save data.
7. **Multiplayer (needs 2 players):** stealing, ownership transfer, a bat hit returning a stolen window to its original slot, a thief's death returning the window, and lock permissions, enforcement, expiry and cooldown.

The tests drive the game through the same functions the prompts and tools call. To cover timing logic without waiting, they move timers forward by adjusting state directly, for example the lock's expiry time and the wild-window lifetime. They also kill characters to exercise the death and respawn paths. A player leaving can't be simulated inside a test, so that case is skipped and was checked by hand on the published game.

In the last run in Studio with 2 players, all 52 checks passed. An earlier run found a real bug: the server would accept a steal of a game pass window even though its prompt was hidden. The server now refuses it, and the test covers it.

**To run the tests:** add both scripts to `ServerScriptService`, open the **Test** tab, choose **Server & Clients** with **2** players, and start. Results print in the **Server** window's Output as `[TEST] PASS` / `[TEST] FAIL` lines, followed by a summary. With only one player, the multiplayer group is skipped.

## Built with Claude

This game was a collaboration between me, my son and Claude (Anthropic), working as a pair programmer.

- **Game design (my son):** the concept and the core ideas. That includes the window types and their names, the six rarity areas from Common to Eternal, the base lock, the bat for stopping thieves, the two game-pass windows and their prices, and the idea for the thumbnail.
- **Direction and verification (me):** I turned those ideas into requirements, set up and ran every playtest in Roblox Studio, read the server Output and screenshots to report problems, and decided what to fix before shipping. Before publishing, I asked for a full review and an automated test suite. I also handled publishing: the Creator Hub setup, the content-maturity questionnaire and account security.
- **Implementation (Claude):** Claude wrote the Luau game script and the test runner, generated the thumbnail, icon and game-pass images, and diagnosed bugs from the Output logs and screenshots I sent.

Issues we found and fixed along the way:

- **Found in code review before publishing:** there was no persistence, so DataStore saving was added with a guard against overwriting saves. A player whose character was removed without dying could be stuck "carrying" a window forever. A base's lock state carried over to its next owner.
- **Found by the test suite:** the server accepted a steal of a game-pass window that it should have refused, even though the prompt was hidden. That rule is now enforced on the server, and a test covers it.
- **Found in playtests:** emoji text came through garbled when the script was copied in with the wrong encoding. Billboard labels piled up at a distance, and window labels covered the screen up close. Labels now use world-space sizing for signs and fixed screen-space sizing with a short `MaxDistance` for window labels.
- **Checked by hand on the published game:** leaving and rejoining keeps your coins and windows. The test suite can't simulate a player leaving, so this was checked in person.

## Run it yourself

1. In Roblox Studio, create a new place from the **Baseplate** template.
2. In **ServerScriptService**, add a `Script` named `StealAWindow` and paste in the contents of `StealAWindow.server.lua`.
3. Optional: add a second `Script` named `TestRunner` with the contents of `TestRunner.server.lua`.
4. Press **Play**. The map, zones, bases and shop are generated when the game starts.
5. To use saving in Studio, publish the place and turn on **Game Settings → Security → Enable Studio Access to API Services**.
6. To sell game passes, create them on the Creator Hub and put their IDs into `GAME_PASSES`.

## Step-by-step guide for young creators

### 🪟 Steal a Window: How to Make Your Game

The whole game is in **one Script**: `StealAWindow.server.lua`
Put it in Roblox Studio and it builds everything by itself: the map, areas, bases, bat and shop!

---

#### How to play

1. In the middle is **WINDOW TOWN**, with 6 areas:
   **COMMON → RARE → EPIC → LEGENDARY → MYTHICAL → ETERNAL** 🌈
2. Walk up to a window and **hold E**. The Normal Window is free, and the others cost coins.
3. Carry it on your back to **your base**. Every window gives you coins every second!
4. Sneak into other bases and **hold E** to **STEAL!** their windows 😈
5. Someone stealing your window? Hit them with your **Bat** 🏏 **BONK!** The window comes back to you.
6. Step on your base's **red LOCK button** and nobody can steal from you for 40 seconds 🔒

##### All the windows

| Area | Windows | Coins per second | Price |
|---|---|---|---|
| COMMON | Normal Window | 1 | Free |
| RARE | Rare Window, Blue Window | 3 | 15 |
| EPIC | Red Window, Yellow Window | 8 | 60 |
| LEGENDARY | Purple Window | 25 | 250 |
| MYTHICAL | Boss Fight Window (the big one!) | 80 | 1000 |
| ETERNAL | 🌈 **Rainbow Window** (THE BEST!) | 300 | 5000 |
| 💎 Game Pass | Strawberry Elephant Window | 500 | 500 Robux |
| 💎 Game Pass | Tung Tung Sahur Window | 500 | 700 Robux |

Game Pass windows **can't be stolen**.

---

#### Step 1: Put the script in

1. Open **Roblox Studio** → **New** → **Baseplate**
2. At the top, click the **View** tab → click **Explorer**
3. In Explorer, move your mouse over **ServerScriptService** → click **+** → **Script**
4. Right-click the Script → **Rename** → call it **StealAWindow**
5. Open the Script, delete `print("Hello world!")`, and paste in **all** the code from `StealAWindow.server.lua`
6. Press **Play** ▶️ and your game starts!

---

#### Step 2: Change the game (make it yours!)

At the very top of the Script you can change:

- **SETTINGS**: how fast you walk, how long the lock lasts, how hard the bat hits
- **AREAS**: how quickly windows appear in each area
- **WINDOW_TYPES**: window names, colours, prices and coins per second
  - Want a new window? Copy one `{ ... },` block and change its name and colour!

---

#### Step 3: Publish

**File** → **Publish to Roblox** → type the name *Steal a Window* → **Create**

##### How many players in a server?
The game has **6 bases**, so **6 players** can play in one server.
On create.roblox.com, set **Max Players = 6** in your game's **Places** settings.
(Want more? Make `NumBases` bigger in the Script, and set Max Players to the same number.)

##### Thumbnail
`thumbnail.png` is ready (the Rainbow Window and a player 🤩).
Upload it on create.roblox.com → your game → **Places / Thumbnails**.

---

#### Step 4: 💎 Make the Game Passes (with a grown-up)

Making them is **free**. You get Robux when someone buys one (Roblox keeps a part of it).

1. create.roblox.com → your game → **Monetization** → **Passes** → **Create a Pass**
2. Name it **Strawberry Elephant Window**, add a picture → **Create**
3. Open the pass → **Sales** → turn **Item for Sale** ON → Price **500** → **Save**
4. Copy the pass's **ID number** (it's the number in the web address)
5. Do the same again for **Tung Tung Sahur Window** with Price **700**
6. In the Script, find `GAME_PASSES` and put the real IDs where it says `Id = 0`:

```lua
local GAME_PASSES = {
	{ Id = 123456789, Robux = 500, Window = "Strawberry Elephant Window" },
	{ Id = 987654321, Robux = 700, Window = "Tung Tung Sahur Window" },
}
```

The **💎 shop** is in the middle of Window Town. Anyone can buy the passes there!

---

#### Something not working?

Click **View** → **Output**, copy the red error, and send it to Claude. Claude will fix it!
