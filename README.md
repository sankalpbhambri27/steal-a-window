# 🪟 Steal a Window: How to Make Your Game

The whole game is in **one Script**: `StealAWindow.server.lua`
Put it in Roblox Studio and it builds everything by itself: the map, areas, bases, bat and shop!

---

## How to play

1. In the middle is **WINDOW TOWN**, with 6 areas:
   **COMMON → RARE → EPIC → LEGENDARY → MYTHICAL → ETERNAL** 🌈
2. Walk up to a window and **hold E**. The Normal Window is free, and the others cost coins.
3. Carry it on your back to **your base**. Every window gives you coins every second!
4. Sneak into other bases and **hold E** to **STEAL!** their windows 😈
5. Someone stealing your window? Hit them with your **Bat** 🏏 **BONK!** The window comes back to you.
6. Step on your base's **red LOCK button** and nobody can steal from you for 40 seconds 🔒

### All the windows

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

## Step 1: Put the script in

1. Open **Roblox Studio** → **New** → **Baseplate**
2. At the top, click the **View** tab → click **Explorer**
3. In Explorer, move your mouse over **ServerScriptService** → click **+** → **Script**
4. Right-click the Script → **Rename** → call it **StealAWindow**
5. Open the Script, delete `print("Hello world!")`, and paste in **all** the code from `StealAWindow.server.lua`
6. Press **Play** ▶️ and your game starts!

---

## Step 2: Change the game (make it yours!)

At the very top of the Script you can change:

- **SETTINGS**: how fast you walk, how long the lock lasts, how hard the bat hits
- **AREAS**: how quickly windows appear in each area
- **WINDOW_TYPES**: window names, colours, prices and coins per second
  - Want a new window? Copy one `{ ... },` block and change its name and colour!

---

## Step 3: Publish

**File** → **Publish to Roblox** → type the name *Steal a Window* → **Create**

### How many players in a server?
The game has **6 bases**, so **6 players** can play in one server.
On create.roblox.com, set **Max Players = 6** in your game's **Places** settings.
(Want more? Make `NumBases` bigger in the Script, and set Max Players to the same number.)

### Thumbnail
`thumbnail.png` is ready (the Rainbow Window and a player 🤩).
Upload it on create.roblox.com → your game → **Places / Thumbnails**.

---

## Step 4: 💎 Make the Game Passes (with a grown-up)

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

## Something not working?

Click **View** → **Output**, copy the red error, and send it to Claude. Claude will fix it!
