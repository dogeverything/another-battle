# TASK-13: Modern Naval CIC — Hệ Thống Giao Diện HUD & Đồng Bộ Scenes

> **Mục tiêu:** Nâng cấp ngôn ngữ giao diện game từ phong cách neon radar cơ bản sang **Modern Naval CIC (Combat Information Center)** — kính mờ tối màu thép hải quân, khung vát góc sắc nét, hệ màu chiến thuật **Steel / Teal / Amber / Crimson** phân cấp thị giác rõ ràng.

---

## 1. Bảng màu chuẩn Modern Naval CIC
- **Nền sâu (Deep Naval Steel):** `#060D18` → `#0B1628`
- **Panel kính mờ (CIC Glass):** `#0D1B2E` (opacity `0.90–0.94`), viền mảnh `1px` thép sáng `#2A4365`
- **Màu đồng minh / Trạng thái sẵn sàng (Tactical Teal):** `#14B8A6` / `#2DD4BF`
- **Màu cảnh báo / Mục tiêu / Đạn đặc biệt (CIC Amber):** `#F59E0B` / `#FBBF24`
- **Màu địch / Trúng đạn / Nguy hiểm (Crimson Alert):** `#EF4444` / `#F43F5E`
- **Chữ chính / Thông số kỹ thuật:** `#E2EDF8` / `#94A3B8` (`Chakra Petch` + `JetBrains Mono`)

---

## 2. Phạm vi & Files phụ trách
- `index.html` — Cập nhật nền khung trình duyệt, bóng đổ và viền CIC cho canvas game.
- `src/utils/RadarRenderer.js` — Định nghĩa `CIC_THEME`, nâng cấp `createRadarBackground`, `createTacticalButton` (vát góc chamfer thật), `drawIsoBoardBase` (mặt biển CIC + khung tọa độ), `createCommanderBadge` (thẻ hồ sơ chỉ huy CIC).
- `src/scenes/MenuScene.js` — Đồng bộ tiêu đề CIC, thanh trạng thái hệ thống và cụm nút chế độ chơi.
- `src/scenes/DeployScene.js` & `src/scenes/BattleScene.js` — Đồng bộ panel thông tin, thanh trạng thái, và các huy hiệu CIC (giữ nguyên 100% logic gameplay & hitbox).

---

## 3. Checklist triển khai
- [x] Export `CIC_THEME` từ `src/utils/RadarRenderer.js` để toàn bộ scene dùng chung hệ màu chuẩn.
- [x] Nâng cấp `createRadarBackground` với thanh CIC Top Bar gọn gàng, lưới tọa độ tinh tế và đường quét nhẹ không rối mắt.
- [x] Nâng cấp `createTacticalButton` sử dụng hình đa giác vát góc (*chamfered polygon*) + viền kim loại mảnh + chốt góc Amber/Teal khi hover.
- [x] Nâng cấp `drawIsoBoardBase` sang mặt biển xanh thép sâu có khung bọc sa bàn CNC, đánh số tọa độ sắc nét.
- [x] Nâng cấp `createCommanderBadge` thành thẻ hồ sơ tác chiến CIC có dải màu quốc gia và viền cắt góc.
- [x] Đồng bộ màu sắc nhấn trên `index.html`, `MenuScene.js`, `DeployScene.js`, `BattleScene.js`.

---

## 4. Tiêu chí nghiệm thu (Definition of Done)
1. Giao diện nhất quán từ `MenuScene` → `LobbyScene` → `CommanderScene` → `DeployScene` → `BattleScene` → `ResultScene`.
2. Không làm hỏng bất kỳ tương tác chuột, xoay tàu, bắn đạn hay kỹ năng Chỉ huy nào.
3. `npm test` (toàn bộ Unit Tests) và `npm run build` thành công 100%.
