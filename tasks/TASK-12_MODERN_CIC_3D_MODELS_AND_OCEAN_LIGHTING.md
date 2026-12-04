# TASK-12: Modern Naval CIC — Nâng Cấp Model 3D PBR, Ánh Sáng & Mặt Biển

> **Mục tiêu:** Nâng cấp toàn bộ 6 mẫu đơn vị 3D và không gian mặt biển Three.js theo phong cách **Modern Naval CIC (Trung Tâm Tác Chiến Hải Quân Hiện Đại)** — sắc nét, có chiều sâu vật liệu kim loại PBR, đèn hàng hải, vệt bọt sóng (*wake*) và ánh sáng tương phản cao.

---

## 1. Phạm vi & Files phụ trách
- `src/three/NavalUnits3D.js` — Nâng cấp hình khối, vật liệu PBR, chi tiết vũ khí, đèn hàng hải (Port/Starboard/Masthead), vệt bọt sóng quanh thân tàu.
- `src/three/ThreeBoardStage.js` — Nâng cấp ACESFilmic Tone Mapping, Procedural Environment Map (PMREM) để phản xạ kim loại thật, ánh sáng CIC 3 điểm và mặt biển động.
- `preview-3d.html` — Nâng cấp trình xem 3D thành **CIC 3D Asset Inspector** với HUD kính mờ vát góc, thông số đơn vị và chế độ ánh sáng.

---

## 2. Checklist triển khai
- [x] **PBR & Environment Lighting (`ThreeBoardStage.js`):**
  - Bật `ACESFilmicToneMapping` và tạo Procedural Environment Map bằng `PMREMGenerator` để bề mặt thép tàu phản chiếu ánh sáng thật thay vì màu bẹt.
  - Thiết lập ánh sáng 3 điểm chuẩn CIC: Key Sunlight lạnh, Hemisphere sky/ocean fill, Rim Light nhấn viền thân tàu.
  - Nâng cấp mặt biển tối hiện đại có gợn sóng động và phản quang nhẹ.
- [x] **Chi tiết Model 3D (`NavalUnits3D.js`):**
  - Thêm đèn hàng hải chuẩn hải quân (đỏ mạn trái, xanh lục mạn phải, đèn trắng nhấp nháy trên cột radar).
  - Thêm vệt bọt sóng (*hull wake*) mờ quanh chân tàu nhấp nhô theo sóng.
  - Bổ sung chi tiết boong tàu: bãi đáp trực thăng chữ `H` trên Thiết giáp hạm / Tuần dương, dải đường băng + tiêm kích đậu trên Tàu sân bay, ống phóng tên lửa VLS, pháo phòng không CIWS, vòm radar trên Căn cứ chỉ huy `+`.
  - Tinh chỉnh vật liệu trạng thái chìm (*Sunk*) có ánh lửa cháy âm ỉ ở khoang hư hại.
- [x] **CIC 3D Showcase (`preview-3d.html`):**
  - Thiết kế lại giao diện preview theo phong cách Modern Naval CIC (kính mờ tối, viền vát góc, nhấn Teal/Amber/Crimson).
  - Thêm bảng thông số kỹ thuật đơn vị (lớp tàu, số ô, vũ khí, quốc gia chỉ huy) và nút chuyển chế độ ánh sáng (*CIC Night* / *Dawn Patrol*).

---

## 3. Tiêu chí nghiệm thu (Definition of Done)
1. Tất cả 6 đơn vị × 5 quốc gia render sắc nét, không lỗi WebGL trên cả `preview-3d.html` và trong `DeployScene` / `BattleScene`.
2. Đèn hàng hải, radar xoay, tháp pháo, cờ quốc gia và vệt sóng hoạt động mượt mà.
3. `npm run build` và `npm test` vượt qua không lỗi.
