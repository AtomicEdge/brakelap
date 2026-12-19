# brakelap

Minimal Godot 4.8 (GDScript) 2D starter for checking the Git workflow and Xbox controller input.

## Clone and run

1. Clone the repository:

```bash
git clone https://github.com/AtomicEdge/brakelap.git
cd brakelap
```

2. Open **Godot 4.8** (standard engine, not .NET).
3. In the Project Manager, choose **Import**, select this folder’s `project.godot`, then **Import & Edit**.
4. Press **F5** (or the Play button) to run the main scene.

You should see a 2D arena, a player chevron, and a HUD in the top-left.

## Controls

| Action | Xbox controller | Keyboard |
| --- | --- | --- |
| Move | Left stick or D-pad | WASD or arrow keys |
| Boost | RT | Shift |
| Brake | LT | Ctrl |
| Pulse / flash | A | Space |

The HUD shows the connected controller name (or a keyboard fallback note), the live left-stick vector, LT/RT values, and which face buttons (A/B/X/Y) are pressed. Plug in or unplug a controller while the game is running to confirm the name updates.

## Pull future updates

From the cloned folder:

```bash
git pull
```

If Godot is already open, it will reload changed scripts and scenes. If the editor asks to reload the project, accept it, then press **F5** again.
