# RockTank — Godot Engine Architecture & Implementation Plan

This roadmap outlines the step-by-step engineering blueprint for building **RockTank**, our 2D top-down dungeon crawler inspired by classic retro mechanics (grid-based room exploration, bump combat, a strict 7-slot inventory, and item-gated world progression) using **Godot Engine**.

---

## Phase 1: Project Setup & Core Grid Systems

### Task 1: Project Initialization & Pixel Art Filtering
* **Goal:** Establish core settings, project resolution, and nearest-neighbor texture filtering for sharp retro visuals.
* **Steps:**
  1. Initialize a new 2D project in Godot.
  2. Configure Project Settings:
     * **Window Size:** Set viewport width/height (e.g., 640x480 or 1280x720).
     * **Stretch Mode:** Set to `canvas_items` or `viewport` with `keep` aspect.
     * **Texture Filtering:** Set default texture filter to **Nearest (Pixel Art)** globally.
  3. Establish directory structure:
     * `res://scripts/core/`
     * `res://scripts/entities/`
     * `res://scripts/systems/`
     * `res://scenes/`
     * `res://assets/sprites/`

### Task 2: Global Constants & Singleton Autoload (`GameConstants.gd` / `Constants.cs`)
* **Goal:** Centralize magic numbers and tile definitions as a global AutoLoad singleton.
* **Steps:**
  1. Create `constants.gd` defining tile metrics:
     ```gdscript
     const TILE_SIZE = 32
     const GRID_WIDTH = 20
     const GRID_HEIGHT = 15
     const MAX_INVENTORY_SLOTS = 7

     enum TileType { FLOOR, WALL, DOOR, ITEM, ENEMY }
     ```
  2. Register it in Project Settings under **AutoLoad** as `Constants`.

---

## Phase 2: Room Architecture & Player Movement

### Task 3: Scene-Based Room Architecture & TileMapLayer (`Room.tscn`)
* **Goal:** Construct modular room scenes using Godot's built-in `TileMapLayer` and container nodes.
* **Steps:**
  1. Create a base `Room.tscn` scene with:
     * A `TileMapLayer` node for static geometry (Floors and Walls).
     * An `ItemSpawns` Node2D container.
     * An `EnemySpawns` Node2D container.
  2. Configure collision layers so walls block entities while floors allow movement.

### Task 4: Grid-Snapping Player Controller (`PlayerController.gd`)
* **Goal:** Implement responsive grid-locked movement with pre-movement raycasting / tile validation.
* **Steps:**
  1. Attach a script to the Player node (`Sprite2D` + `Area2D` / `RayCast2D`).
  2. Capture directional input vectors (`ui_up`, `ui_down`, `ui_left`, `ui_right`).
  3. Before committing a grid step to $(X', Y')$, execute a tile query:
     ```
                [ Target Tile Query ]
                          │
              ┌───────────┼───────────┐
              ▼           ▼           ▼
         [ == Wall ]  [ == Enemy ]  [ == Item ]
              │           │           │
          (Blocked)  (Bump Combat) (Pickup/Check)
     ```
  4. Use Godot's `Tween` system for smooth grid transitions without drifting off-pixel.

---

## Phase 3: Combat, Inventory, & Room Transitions

### Task 5: Bump Combat System & Enemy Entity (`EnemyController.gd`)
* **Goal:** Execute real-time bump-to-attack interactions when colliding with enemy coordinates.
* **Steps:**
  1. Create `EnemyController.gd` managing HP, attack power, and rewards.
  2. Inside `PlayerController.gd`, when stepping into an enemy tile:
     * Invoke `enemy.take_damage(player.get_attack_power())`.
     * Factor in equipped weapon/armor stats.
     * If enemy health drops to $\le 0$, free the enemy node and mark the kill state in the room tracker.

### Task 6: The 7-Slot Inventory System (`InventoryManager.gd` - AutoLoad)
* **Goal:** Enforce a strict maximum cap of **7 items** with auto-pickup triggers.
* **Steps:**
  1. Create an AutoLoad singleton `InventoryManager` tracking an array capped at `MAX_INVENTORY_SLOTS = 7`.
  2. Create `ItemPickup.gd` attached to floor item nodes.
  3. Implement collision/position check: when the player occupies an item's tile, check `inventory.size() < 7`.
  4. If space permits, add item data to inventory and queue-free the world item node; otherwise, leave it on the ground.

### Task 7: Screen-by-Screen Viewport Room Transitions (`RoomManager.gd`)
* **Goal:** Detect when the player crosses screen boundaries and instantly shift the viewport or load adjacent room scenes.
* **Steps:**
  1. Create `RoomManager.gd` to handle dungeon flow.
  2. Monitor player position relative to grid bounds ($X < 0$, $X \ge GRID\_WIDTH$, etc.).
  3. When an edge is breached:
     * Unload the current room scene.
     * Load the adjacent room scene.
     * Reposition the player to the exact opposite side of the new screen to maintain seamless dungeon traversal.

---

## Phase 4: Puzzles, Obstacles, & Game Loop

### Task 8: Item-Gated Obstacles & Interactive Objects (`InteractiveObject.gd`)
* **Goal:** Build environmental roadblocks requiring specific inventory items to bypass.
* **Steps:**
  1. Create base script for doors, dark rooms, locked chests, and NPC roadblocks.
  2. Implement item validation hooks against `InventoryManager`:
     * *Vampire / Entity:* Requires Cross / Sacred Relic.
     * *Dark Room:* Requires Lamp / Torch.
     * *Locked Door / Chest:* Requires matching Key.
     * *Secret Walls:* Revealed via Wand item.
  3. Open paths or spawn reward nodes upon successful item verification.

### Task 9: HUD & Win/Loss Loop Integration (`HUD.tscn`)
* **Goal:** Render the 7-slot inventory UI grid, player health status, and victory/defeat screens.
* **Steps:**
  1. Create a CanvasLayer HUD displaying 7 inventory slots visually.
  2. Connect player health signals to health bar UI elements.
  3. Monitor victory conditions (reaching courtyard exit with target treasures) vs. Game Over (HP = 0).
  4. Implement UI screen overlays to complete the core loop.
