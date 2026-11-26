# Godot 4 Supermarket Simulator Template

A free, small first-person supermarket simulator for **Godot 4**: pick up a box of stock, fill the shelves, customers come in and take what they want, then you scan their items at the till and they pay. Plain GDScript (MIT) and free CC0 low-poly store models, so you can copy anything into your own game.

**Open `project.godot` in Godot 4.x and press F5.** No addons, no C#.

![Demo: the shopkeeper picks up a box of Fizz Cola from a pallet, fills a shelf can by can, walks to the counter, scans a customer's two cereal boxes and a cola, and the customer pays 8.20 dollars and waves](docs/demo.gif)

*(Recorded with `tools/record.sh`: the real game, driven by a small autopilot script.)*

## What it does

- **Stocking.** Pallets in the back corner hold delivery boxes (20 colas or 10 cereal boxes). Pick one up, look at a shelf of the same product and press **E** or click: one item per press, hold to keep stocking. The wrong shelf says so. **Q** drops the box.
- **Data-driven shelves.** Each shelf holds one product. Its 4 boards lay out `columns x rows` slots from the product's size in a single table (`scripts/products.gd`), eye level first. Every board has a price strip with the product name and price.
- **Customers.** Blocky shoppers walk in every 9-15 seconds (at most 3 inside), go to shelves that have what they want, take 1-3 items, queue at the counter and wait. If everything they want is sold out they leave without buying.
- **Checkout.** Their items land on the counter. Look at the counter and press E / click to scan one item at a time (a short beep, made in code). When the last one is scanned they pay, the money goes up and they wave and leave. The queue moves up.
- **First-person controller** with mouse look (click to capture the mouse, Esc to free it), walk and run.
- **HUD** built in code: money and customers served, a crosshair that lights up on usable things, a prompt that says what E will do ("Stock Fizz Cola", "Scan Crunchy Oats $3.50"), the checkout total, the box you carry, short messages, a controls panel.
- **A headless smoke test** that plays the whole loop through the real crosshair ray and input actions.

About 1,700 lines of commented, typed GDScript. The shop (floor, walls, windows, counter, lights, signs) is built in code, so the only files you import are the CC0 `.glb` models and one font.

![Screenshot: at the counter, a customer waits behind two cereal boxes and a cola; the checkout panel reads 0 / 3 scanned; the prompt reads Scan Crunchy Oats $3.50](docs/screenshot.png)

![Screenshot: stocking a shelf with Fizz Cola; price strips read $1.20 Fizz Cola; the box in hand has 11 left](docs/screenshot-stocking.png)

## Run it

1. Install **Godot 4.x** from [godotengine.org](https://godotengine.org/download). Tested with **Godot 4.7.2**. It only uses long-standing 4.x features, so 4.3 and newer should work, but I have not tried older versions.
2. Clone or download this repo.
3. In the Project Manager choose **Import**, pick `project.godot`, open it and press **F5**. Click the game window once to look around with the mouse.

The project uses the *Forward+* renderer (desktop). The first import takes a few seconds.

### Controls

| Input | Action |
| --- | --- |
| `W A S D` / arrow keys | Move |
| Mouse | Look (click the window first; `Esc` frees the mouse) |
| `E` or left click | Use what is under the crosshair: pick up a box, stock a shelf, scan an item |
| Hold `E` / left button on a shelf | Keep stocking |
| `Q` | Drop the box you carry |
| `Shift` | Run |
| `H` | Hide the controls panel |

## How it works

```
scenes/main.tscn        Main (main.gd): Store, Customers, Player, HUD
scenes/player.tscn      CharacterBody3D, Head/Camera3D, BoxHolder (the box in your hands)
scenes/customer.tscn    a Node3D with customer.gd; the model is loaded in code
scripts/products.gd     the product table: name, price, model, size, shelf layout, box size
scripts/store.gd        builds the room and places shelves, pallets, the checkout (SHELVES / PILES tables)
scripts/shelf.gd        one wall shelf: slots from the product size, add_item() / take_item(), price strips
scripts/stock_pile.gd   a pallet of boxes for one product (never runs out)
scripts/checkout.gd     counter, till, queue, scanning, payment, the beep
scripts/customer.gd     ENTER -> SHOP -> QUEUE -> AT_COUNTER -> LEAVE, straight-line walking
scripts/player.gd       first-person controller, crosshair ray, carrying a box
scripts/interact.gd     the small "usable thing" contract (prompt / can_use / use)
scripts/hud.gd          money, crosshair, prompt, checkout panel, box, messages, controls
scripts/main.gd         money, customer arrivals
scripts/input_setup.gd  registers the input actions in code (change the table to rebind)
scripts/anim_util.gd    makes the imported .glb clips loop
scripts/autopilot.gd    scripted demo used only for recording the GIF (`--autopilot`)
tools/smoke_test.gd     headless test; tools/record.sh re-records the GIF and screenshots
```

Anything the crosshair can use follows one tiny contract (`scripts/interact.gd`): it adds an invisible box on the *interact* physics layer with `Interact.add_body()`, and has three methods, `prompt(player)`, `can_use(player)` and `use(player)`. Shelf, pallet and checkout all do this; a door, a light switch or a bin would too.

### Extend it

- **Another product:** add the `.glb` to `assets/store/`, one entry to `Products.ALL` (name, price, size, columns, rows, box size), one line to `SHELVES` and one to `PILES` in `scripts/store.gd`. The shelf lays it out by itself.
- **Buying stock:** the pallets never run out. Charge `money` in `StockPile.use()` and you have a cost per box; a proper order screen is the next step.
- **Opening hours, a day summary, upgrades, saving:** none of these are in here on purpose. `main.gd` holds the money and the counters; that is the place to start.
- **Other characters:** any rigged `.glb` with `idle`, `walk` and `wave` clips works as a customer; add its path to `Customer.CHARACTERS`.

### Tests

```bash
# imports the project and runs the main scene for a few seconds; should print no errors
godot --headless --path . --quit-after 300

# the smoke test: prints one "ok" line per check and "SMOKE TEST: PASSED"
godot --headless --fixed-fps 60 --path . --script res://tools/smoke_test.gd
```

## Assets and licences

- **Code** (`scripts/`, `scenes/`, `tools/`, `project.godot`): MIT, see [LICENSE](LICENSE).
- **3D models, animations, textures** in `assets/`: **CC0 1.0 (public domain)**, see [assets/LICENSE-ASSETS.txt](assets/LICENSE-ASSETS.txt). Use them for anything, commercial included, no credit needed. They are the free samples of my packs; nothing from a paid pack is in this repo.
- **Font** `assets/fonts/Fredoka-Bold.ttf`: SIL Open Font License 1.1, see [assets/fonts/OFL.txt](assets/fonts/OFL.txt).

**Honest note:** I (Vuena) made these models myself with my own procedural Blender Python code, which I wrote with AI help. The meshes and textures are not AI-generated. This template's code was also written with AI assistance, then tested by running it (the smoke test above).

## More

This is a small free lite version. The full paid Godot 4 template is **Store Sim Starter**: https://vuena.itch.io/store-sim-starter-godot

It has an order computer and deliveries, boxes you open and carry, card and cash payment with change, a day cycle with a summary, upgrades and a second room, saving, a themed UI, and all 317 models of the Store & Supermarket Simulator Kit. None of its code or files are in this repo.

The models on their own (Unity, Unreal, Godot, GLB, FBX): [Store & Supermarket Simulator Kit](https://vuena.itch.io/store-simulator-kit). Free CC0 models: [Vuena Free Mega Starter](https://vuena.itch.io/vuena-free-mega-starter).

If you make something with this, I would love to see it.
