# Another Battle — 3D Tactical Naval Warfare Diorama (Godot 4)

A turn-based tactical naval warfare game (10×10 grid, 6 units = 22 cells, 3 ammo types + Flare Recon, and 6 Commanders with unique skills), supporting **PvE AI**, **Local PvP**, and **Online / LAN PvP**.

## Project Structure
- `godot/` — 3D Stylized Naval War-Room Diorama game client (Godot 4.7.2, GL Compatibility / WebGL 2).
- `server/` — WebSocket multiplayer server (`ws`) handling matchmaking, lobbies, Fog of War serialization, turn timers, and Online/LAN PvP sync (`index.js`, `roomManager.js`, `boardSerializer.js`).
- `src/shared/` — Shared core game logic used by the WebSocket server and unit tests (`npm test`).

---

## 1. Playing Locally / Over LAN
1. **Start the WebSocket server** (only required for Online/LAN PvP):
   ```bash
   npm install
   npm run dev:server
   ```
   The server will print both `Local: ws://127.0.0.1:3006` and `LAN: ws://<YOUR_IP>:3006`.
2. **Launch the game:** Open `godot/project.godot` in Godot 4.7.2 and press **F5** (or export `Windows Desktop` to `builds/AnotherBattle.exe` to share with a second machine).

---

## 2. Deploying Online (GitHub Pages + Render.com)

### Step A: Deploy the WebSocket Server to Render.com (Free)
1. Push this repository to GitHub (branch `main`).
2. Go to [Render.com](https://render.com) → **New → Blueprint** (or **Web Service**) → select this GitHub repository.
3. Render automatically reads `render.yaml` and deploys `server/index.js`.
4. Once deployed, copy your server URL (e.g., `wss://another-battle-ws.onrender.com`) and update `DEFAULT_WEB_SERVER_URL` in `godot/scripts/autoload/network_manager.gd` (or enter it directly in the `Server:` field on the Lobby screen).

### Step B: Auto-Deploy the Web Client to GitHub Pages
1. Open your GitHub repository → **Settings → Pages → Build and deployment → Source** → select **GitHub Actions**.
2. On every push to `main`, `.github/workflows/deploy-pages.yml` automatically exports the Godot Web (HTML5) build and publishes it to GitHub Pages.
3. Open the GitHub Pages URL in a browser to play (PvE, Local PvP, and Online PvP via `wss://...`).
