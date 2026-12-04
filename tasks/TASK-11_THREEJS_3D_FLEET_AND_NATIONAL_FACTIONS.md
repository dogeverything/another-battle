# TASK-11: ĐỒ HỌA 3D THREE.JS, BÀN ĐẤU 2.5D DUEL FIELD & ĐẶC TRƯNG QUỐC GIA THEO CHỈ HUY

> **Trạng thái:** ✅ Hoàn thành | **Độ ưu tiên:** P1 (High)
> **Modules liên quan:** `src/three/NavalUnits3D.js`, `src/three/ThreeBoardStage.js`, `src/utils/RadarRenderer.js`, `src/scenes/DeployScene.js`, `src/scenes/BattleScene.js`, `src/scenes/ResultScene.js`, `preview-3d.html`

---

## 1. Mục tiêu (Objectives)
1. **Nâng cấp bàn đấu sang phối cảnh 2.5D Duel Field (Yu-Gi-Oh! Perspective Trapezoid):**
   - Ánh xạ tọa độ 1 điểm tụ chính xác (`gridToIso` / `screenToGrid` chế độ `DUEL_FIELD`) kèm vát cạnh 3D Duel Disk phía trước, thanh năng lượng 2 bên sân và vùng đánh dấu xác tàu (`drawSunkUnitZone`) viền vàng/hồng tương phản cao.
2. **Dựng mô hình 3D Chi Tiết Cao bằng Three.js (`NavalUnits3D.js` & `ThreeBoardStage.js`):**
   - Dựng 6 đơn vị hải quân bằng khối 3D PBR (`THREE.ExtrudeGeometry`, `THREE.MeshStandardMaterial`, đổ bóng `PCFSoftShadowMap`, vòng bọt nước `wake ring`, radar xoay, tháp pháo tự đảo hướng, hiệu ứng nghiêng chìm 3D khi bị tiêu diệt).
   - Hiệu chuẩn ma trận `THREE.PerspectiveCamera` (`calibrateToSpec`) khớp 100% tới từng pixel với bàn đấu `DUEL_FIELD` trong Phaser.
3. **Cá nhân hóa Mô hình 3D & Quốc kỳ theo Quốc gia của từng Chỉ huy (`National Faction Identity`):**
   - Mỗi chỉ huy sở hữu bảng màu thân tàu/mặt boong đặc trưng của hải quân quốc gia tương ứng, chi tiết kiến trúc đài chỉ huy riêng, và **Quốc kỳ 3D tung bay trên cột ăng-ten đài chỉ huy** của mọi tàu chiến lẫn Căn cứ chữ `+`.

---

## 2. Thiết kế Đặc trưng Quốc gia theo 5 Chỉ huy

| Mã Chỉ huy | Tên Chỉ huy | Quốc gia | Quốc kỳ trên Đài Chỉ Huy | Đặc trưng Thiết kế Thân tàu & Thượng tầng 3D |
| :--- | :--- | :--- | :--- | :--- |
| **`SPLITTER`** | **Kael Vance** | 🇺🇸 Hoa Kỳ (US Navy) | Cờ Hoa Kỳ (Sao trắng nền xanh & sọc đỏ trắng) | Thân xám xanh Haze Gray (`0x284b6e`), vạch sơn mũi trắng-lam, đài chỉ huy vát góc AEGIS SPY-1. |
| **`PHANTOM`** | **Vespera Noctis** | 🇫🇷 Pháp (Marine Nationale) | Cờ Tam Sắc Pháp (Xanh - Trắng - Đỏ dọc) | Thân tàng hình vát phẳng kiểu hộ vệ hạm *La Fayette* (`0x251b47`), viền năng lượng tím (`0xc77dff`). |
| **`EVACUATOR`** | **Akira Sato** | 🇯🇵 Nhật Bản (JMSDF) | Cờ Mặt Trời Mọc (Nền trắng, mặt trời đỏ) | Thép xanh sẫm cảng Kure (`0x163d4f`), tháp thượng tầng nhiều tầng kiểu Pagoda Mast, huy hiệu mũi đỏ. |
| **`SONAR`** | **Lyra Chen** | 🇨🇳 Trung Quốc (PLAN Type-055) | Cờ Đỏ 5 Sao Vàng | Tháp radar tích hợp liền khối kiểu khu trục hạm *Type-055*, thân xanh ngọc (`0x1b3f54`), viền vàng kim (`0xffe66d`). |
| **`FOG`** | **Viktor Krane** | 🇷🇺 Nga (Northern Fleet) | Cờ Tam Sắc Nga (Trắng - Xanh - Đỏ ngang) | Thân xám thép Bắc Cực (`0x243342`), **mặt boong sơn đỏ gạch đặc trưng tuần dương hạm lớp Kirov (`0x7c2d23`)**, ống xả khói đôi. |

---

## 3. Tiêu chí nghiệm thu (Acceptance Criteria)
- [x] Ở `DeployScene`, `BattleScene` và `ResultScene`, toàn bộ tàu chiến và căn cứ hiển thị đúng bảng màu quốc gia và **cờ quốc gia tung bay trên đài chỉ huy** tương ứng với `commanderId` của phe đó.
- [x] Lá cờ trên đài chỉ huy có chuyển động phấp phới theo gió (`flags` animation trong `ThreeBoardStage`).
- [x] Trang xem thử `preview-3d.html` cho phép chuyển đổi qua lại giữa 5 Chỉ huy / Quốc gia để kiểm tra trực quan.
- [x] Đạt 5/5 bộ kiểm thử tự động (`npm test`) và build production (`npm run build`) không có lỗi.
