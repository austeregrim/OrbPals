<p align="center">
  <img src="assets/logo.png" alt="OrbPals" width="520" />
</p>

# OrbPals 🐾

OrbPals is a physics-driven, interactive desktop and tablet pet application inspired by classic desktop pets like *Oddballz*. Your OrbPals bounce, squish, wander around your desktop windows (or inside Play Pen Mode), eat snacks, play with toys, hatch from DNA eggs, dig up rare materials, and react dynamically to your interactions!

<p align="center">
  <img src="docs/screenshots/orbpals_showcase.png" alt="Meet the OrbPals — real in-engine starters Grubby, Slinky, Glub, and Gonzo plus procedural DNA breeds Danko and Spomby" width="100%" />
</p>

---

## 📸 Screenshots

| Play Pen & Interactive Toys | Pet Dispenser & 3-Column Portrait Roster |
| :---: | :---: |
| ![Play Pen with OrbPals, toys, bubbles, doodles, and incubating egg](docs/screenshots/playpen_action.png) | ![Pet Dispenser drawer with 4x2 toolbar and 3-column portrait roster](docs/screenshots/dispenser_roster.png) |

<p align="center">
  <img src="docs/screenshots/genetic_builder.png" alt="Genetic Builder with live DNA double helix" width="78%" />
  <br />
  <sub><em>Genetic Builder &amp; live DNA Double Helix assembly (8/12 bases ready to synthesize a hatchable egg)</em></sub>
</p>

---

## 🚀 How to Run

### Option 1: Download Release Binaries (Recommended)
Download pre-built standalone executables (Linux `x86_64` / `arm64`, Windows `.exe`, and release-signed Android `.apk`) directly from the official releases page:
👉 **[OrbPals Releases](https://github.com/austeregrim/OrbPals/releases/latest)**

Simply download the file for your platform and run `OrbPals` (or install `OrbPals.apk` on Android)!

### Option 2: Run / Build from Source
1. Download and install [Godot Engine 3.6](https://godotengine.org/download/archive/).
2. Clone or download this repository.
3. Open Godot, click **Import**, and select the `project.godot` file in the project folder.
4. Press `F5` (or click **Play**) to run the project immediately.
5. To export a standalone binary: go to **Project > Export...**, select your OS platform, and click **Export Project**.

---

## 🕹️ How to Play & Interact

### 🚰 Dispenser Drawer & Portrait Roster
* **Bringing out an OrbPal**: Open the **Dispenser Drawer** (top-right side tab), browse the **3-column portrait tile grid** (filterable by *All*, *Playing*, or *Home*), and click **Call Out**.
* **Recalling & Managing**: Use **Recall** to return a pet to the dispenser, **Recall All** to retrieve every active pet, or **Manage** to organize your roster.
* **Cleaning Up**: Use the **Mop** or **Bath Spray Bottle** to clean up messes and give your OrbPals a bubbly bath!

### 🍎 Feeding, Toys & Cozy Activities
* **Feeding**: Dispense a **Food Bowl**, **Milk Bottle**, or **Cookie** treat—nearby OrbPals will spot it, hop over, and eat when hungry.
* **Toys & Tools**:
  * **Bouncy Ball**: Throw it for your OrbPals to chase and fetch (*tip*: don't hit them too hard repeatedly!).
  * **Chew Toy & Stuffed Animal**: Claimable comfort toys that pets guard, carry, and retrieve.
  * **Music Boombox**: Tap to play procedural music tracks (watch out—smacking it repeatedly breaks it until repaired!).
  * **Bubble Wand**: Blow floating rainbow bubbles for pets (and players!) to pop.
  * **Trampoline**: Gives OrbPals joyful high bounces across the play pen.
  * **Cozy Bed**: A comfy spot for sleepy pets to curl up and recharge.
  * **Doodle Crayon**: Draw colorful fading doodles right on the play pen canvas!

### 🖐️ Direct Pet Interactions
* **Petting & Poke**: Click or rub an OrbPal to pet, cuddle, or squish them.
* **Pick Up & Toss**: Left-click and hold on an OrbPal to drag them across your screen. Release while moving to toss them in the air!
* **Walk Command**: Click and hold on an open area for a short moment (~0.35s) to signal your OrbPals to walk over.
* **Digging**: OrbPals naturally dig holes to unearth raw materials and gene fragments.

---

## 🧬 Materials, Eggs & Genetic Builder

### 📦 Inventory & Material Deconstruction
When your OrbPal digs up items (like *Ancient Fossils*, *Starlight Crystals*, *Bio Slime*, or *Glowing Amber*), they are stored in your **Inventory** drawer.
* Select a raw material and click **Deconstruct** to break it down into genetic building blocks (Adenine, Thymine, Cytosine, Guanine, Sugar, Phosphate, Methyl, and Nucleotide Polymers).

### 🥚 Genetic Builder & Hatchable Eggs
Unleash your inner scientist in the **Genetic Builder** drawer!
1. Combine harvested DNA fragments to assemble a glowing live **DNA double helix** (6–12 bases).
2. Enter a custom name (or roll a unique generated name with **New**).
3. Click **Synthesize Egg!** to drop a **2-minute hatchable egg** into the play pen—tap it or let pets warm it to help it hatch!
4. Your custom OrbPal hatches with procedural colors, patterns, anatomy, wings/horns/tails, and vocal genetics, and is automatically saved into your permanent roster.

---

## ⚙️ Settings Panel Options

Open the **Settings Panel** drawer to customize your experience:

* **Play Pen Mode**: Toggles a safe, contained play pen window instead of full desktop passthrough mode (enabled automatically on Android).
* **Cozy Night Mood**: *Auto*, *On*, or *Off* starry night sky atmosphere.
* **Screen Selector**: Choose which monitor your OrbPals live on in multi-monitor setups (or *All Screens*).
* **Target FPS & UI Scale**: Tune frame rate limits (30 / 60 / 90 / 120 / Unlimited) and HiDPI UI scaling.
* **Window Obstacles**: Enables active window boundary detection so OrbPals can walk on top of open desktop windows.
* **Old Age / Pet Mortality**: Toggle natural aging and mortality.
* **Theme Color**: Customize UI panel and play pen accent colors.
