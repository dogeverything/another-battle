# Another Battle — Sa Bàn Hải Chiến Chiến Thuật 3D (Godot 4)

Game chiến thuật hải chiến theo lượt (10×10, 6 đơn vị = 22 ô, 3 loại đạn pháo, 5 Chỉ huy với kỹ năng riêng), hỗ trợ **PvE AI**, **Local PvP** và **Online / LAN PvP**.

## Cấu trúc dự án
- `godot/` — Client game 3D Stylized Naval War-Room Diorama (Godot 4.7.2, GL Compatibility / WebGL 2).
- `server/index.js` — Máy chủ WebSocket (`ws`) xử lý phòng chờ, Fog of War và đồng bộ trận đấu Online/LAN PvP.
- `src/shared/` — Logic lõi dùng chung cho máy chủ WebSocket và unit tests (`npm test`).

---

## 1. Chơi Local / Mạng LAN
1. **Chạy WebSocket server** (chỉ cần khi chơi Online/LAN PvP):
   ```bash
   npm install
   npm run dev:server
   ```
   Server sẽ tự in địa chỉ `Local: ws://127.0.0.1:3006` và `LAN: ws://<IP_MAY_BAN>:3006`.
2. **Mở game:** Mở `godot/project.godot` trong Godot 4.7.2 rồi bấm **F5** (hoặc Export `Windows Desktop` ra `builds/AnotherBattle.exe` để gửi cho máy 2).

---

## 2. Deploy Chơi Online (GitHub Pages + Render.com)

### Bước A: Deploy WebSocket Server lên Render.com (Miễn phí)
1. Push repo này lên GitHub (nhánh `main`).
2. Vào [Render.com](https://render.com) → **New → Blueprint** (hoặc **Web Service**) → chọn repo GitHub này.
3. Render sẽ tự đọc file `render.yaml` và deploy `server/index.js`.
4. Sau khi deploy xong, copy URL của bạn (ví dụ `wss://another-battle-ws.onrender.com`) và cập nhật vào `DEFAULT_WEB_SERVER_URL` trong `godot/scripts/autoload/network_manager.gd` (hoặc nhập trực tiếp vào ô `Server:` trong màn hình Lobby).

### Bước B: Tự động Deploy Game lên GitHub Pages
1. Vào GitHub Repo → **Settings → Pages → Build and deployment → Source** → chọn **GitHub Actions**.
2. Mỗi lần push lên nhánh `main`, workflow `.github/workflows/deploy-pages.yml` sẽ tự động export bản Godot Web (HTML5) và xuất bản lên GitHub Pages.
3. Mở link GitHub Pages trên trình duyệt để chơi ngay (PvE, Local PvP và Online PvP qua `wss://...`).
