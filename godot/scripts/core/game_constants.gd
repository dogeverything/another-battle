class_name GameConstants
extends RefCounted

const GRID_SIZE := 10
const COL_LABELS := ["A", "B", "C", "D", "E", "F", "G", "H", "I", "J"]
const ROW_LABELS := ["1", "2", "3", "4", "5", "6", "7", "8", "9", "10"]
const TOTAL_BASE_CELLS := 22
const TRAP_MAX_COUNT := 6

const MODE_ONLINE_PVP := "ONLINE_PVP"
const MODE_LOCAL_PVP := "LOCAL_PVP"
const MODE_PVE_AI := "PVE_AI"

const AMMO_STANDARD := "STANDARD"
const AMMO_CLUSTER := "CLUSTER"
const AMMO_RICOCHET := "RICOCHET"
const SKILL_FLARE := "FLARE"

const UNIT_TEMPLATES := [
	{
		"id": "command_base",
		"type": "base",
		"name": "Căn Cứ Chỉ Huy",
		"shortName": "Căn Cứ (+)",
		"size": 5,
		"rotatable": false,
		"isDecoy": false,
		"shape": [
			{"dx": 0, "dy": 0},
			{"dx": -1, "dy": 0},
			{"dx": 1, "dy": 0},
			{"dx": 0, "dy": -1},
			{"dx": 0, "dy": 1}
		],
		"color": 0x00f5d4,
		"imagePath": "res://assets/units/command_base.jpg",
		"description": "Hình chữ thập (+) 5 ô kiên cố"
	},
	{
		"id": "carrier",
		"type": "ship",
		"name": "Tàu Sân Bay",
		"shortName": "Tàu Sân Bay",
		"size": 5,
		"rotatable": true,
		"isDecoy": false,
		"shape": [
			{"dx": 0, "dy": 0},
			{"dx": 1, "dy": 0},
			{"dx": 2, "dy": 0},
			{"dx": 3, "dy": 0},
			{"dx": 4, "dy": 0}
		],
		"color": 0x00bbf9,
		"imagePath": "res://assets/units/carrier.jpg",
		"description": "Soái hạm dài 5 ô"
	},
	{
		"id": "battleship",
		"type": "ship",
		"name": "Thiết Giáp Hạm",
		"shortName": "Thiết Giáp",
		"size": 4,
		"rotatable": true,
		"isDecoy": false,
		"shape": [
			{"dx": 0, "dy": 0},
			{"dx": 1, "dy": 0},
			{"dx": 2, "dy": 0},
			{"dx": 3, "dy": 0}
		],
		"color": 0x4ea8de,
		"imagePath": "res://assets/units/battleship.jpg",
		"description": "Chiến hạm hạng nặng 4 ô"
	},
	{
		"id": "cruiser_1",
		"type": "ship",
		"name": "Tàu Tuần Dương Alpha",
		"shortName": "Tuần Dương α",
		"size": 3,
		"rotatable": true,
		"isDecoy": false,
		"shape": [
			{"dx": 0, "dy": 0},
			{"dx": 1, "dy": 0},
			{"dx": 2, "dy": 0}
		],
		"color": 0x48bfe3,
		"imagePath": "res://assets/units/cruiser.jpg",
		"description": "Tàu tuần dương 3 ô"
	},
	{
		"id": "cruiser_2",
		"type": "ship",
		"name": "Tàu Tuần Dương Bravo",
		"shortName": "Tuần Dương β",
		"size": 3,
		"rotatable": true,
		"isDecoy": false,
		"shape": [
			{"dx": 0, "dy": 0},
			{"dx": 1, "dy": 0},
			{"dx": 2, "dy": 0}
		],
		"color": 0x56cfe1,
		"imagePath": "res://assets/units/cruiser.jpg",
		"description": "Tàu tuần dương 3 ô"
	},
	{
		"id": "scout",
		"type": "ship",
		"name": "Tàu Do Thám",
		"shortName": "Tàu Do Thám",
		"size": 2,
		"rotatable": true,
		"isDecoy": false,
		"shape": [
			{"dx": 0, "dy": 0},
			{"dx": 1, "dy": 0}
		],
		"color": 0x64dfdf,
		"imagePath": "res://assets/units/scout.jpg",
		"description": "Tàu trinh sát cơ động 2 ô"
	}
]

const PHANTOM_SHIP_TEMPLATE := {
	"id": "phantom_decoy",
	"type": "decoy",
	"name": "Thuyền Ma (Mồi Nhử)",
	"shortName": "Thuyền Ma",
	"size": 3,
	"rotatable": true,
	"isDecoy": true,
	"shape": [
		{"dx": 0, "dy": 0},
		{"dx": 1, "dy": 0},
		{"dx": 2, "dy": 0}
	],
	"color": 0xc77dff,
	"imagePath": "res://assets/units/phantom.jpg",
	"description": "Mồi nhử 3 ô đánh lừa radar địch"
}

const AMMO_TYPES := {
	"STANDARD": {
		"id": "STANDARD",
		"name": "Pháo 1x1",
		"shortName": "Pháo 1x1",
		"infinite": true,
		"maxCharges": 999,
		"radius": 0,
		"color": Color("#00F5D4"),
		"description": "Bắn 1 ô mục tiêu chỉ định. Không giới hạn số lần."
	},
	"CLUSTER": {
		"id": "CLUSTER",
		"name": "Tên Lửa 3x3",
		"shortName": "Tên Lửa 3x3",
		"infinite": false,
		"maxCharges": 1,
		"radius": 1,
		"color": Color("#FF6B35"),
		"description": "Phóng loạt tên lửa diện rộng đánh phủ toàn bộ vùng 3x3 (9 ô). Dùng 1 lần/trận."
	},
	"RICOCHET": {
		"id": "RICOCHET",
		"name": "Ngư Lôi (+2 Ô)",
		"shortName": "Ngư Lôi +2",
		"infinite": false,
		"maxCharges": 1,
		"bounceCount": 2,
		"color": Color("#FFE66D"),
		"description": "Phóng ngư lôi tách đầu đánh vào ô mục tiêu và 2 ô ngẫu nhiên chưa bắn. Dùng 1 lần/trận."
	}
}

const COMMANDERS := {
	"SPLITTER": {
		"id": "SPLITTER",
		"name": "Kael Vance",
		"title": "Kiến Trúc Sư Hạm Đội",
		"faction": "Liên Minh Đại Tây Dương",
		"skillName": "Phân Tách",
		"phase": "DEPLOY",
		"phaseLabel": "Kỹ năng Dàn Trận",
		"portraitPath": "res://assets/commanders/kael_vance.jpg",
		"faceRect": Rect2(0.18, 0.03, 0.66, 0.66),
		"voicePrefix": "kael_vance",
		"accentColor": Color("#00E5FF"),
		"hullColor": Color("#9FB2C2"),
		"deckColor": Color("#465461"),
		"secondaryColor": Color("#24527A"),
		"trimColor": Color("#00D8E8"),
		"frameStyle": "wood",
		"frameWoodColor": Color("#A98465"),
		"frameWoodRoughness": 0.66,
		"frameTrimColor": Color("#C89B52"),
		"quote": "\"Chia nhỏ đội hình, nhân đôi bất ngờ chiến thuật!\"",
		"description": "Chia 1 đơn vị lớn (> 1 ô) thành 2 đơn vị nhỏ hơn độc lập khi thiết kế đội hình.",
		"stats": {"difficulty": "Trung bình", "difficultyStars": 3, "attack": 72, "defense": 88, "tactics": 90}
	},
	"PHANTOM": {
		"id": "PHANTOM",
		"name": "Vespera Noctis",
		"title": "Bóng Ma Biển Sâu",
		"faction": "Hạm Đội Bóng Tối",
		"skillName": "Thuyền Ma",
		"phase": "DEPLOY",
		"phaseLabel": "Kỹ năng Dàn Trận",
		"portraitPath": "res://assets/commanders/vespera_noctis.jpg",
		"faceRect": Rect2(0.16, 0.02, 0.68, 0.68),
		"voicePrefix": "vespera_noctis",
		"accentColor": Color("#DF7BFF"),
		"hullColor": Color("#4B4F5E"),
		"deckColor": Color("#8A92A6"),
		"secondaryColor": Color("#5B3A82"),
		"trimColor": Color("#C97BFF"),
		"frameStyle": "wood",
		"frameWoodColor": Color("#34303B"),
		"frameWoodRoughness": 0.54,
		"frameTrimColor": Color("#B6C0CC"),
		"quote": "\"Thứ chúng thấy trên radar chỉ là cái bóng của tử thần.\"",
		"description": "Thêm 1 Thuyền Ma dài 3 ô làm mồi nhử. Khi bị bắn vẫn báo TRÚNG cho tới khi cả 3 ô bị hạ.",
		"stats": {"difficulty": "Dễ", "difficultyStars": 2, "attack": 68, "defense": 92, "tactics": 85}
	},
	"TRAPPER": {
		"id": "TRAPPER",
		"name": "Trần Đại Nghĩa",
		"title": "Bậc Thầy Quân Giới",
		"faction": "Việt Nam",
		"skillName": "Bẫy Cảm Biến",
		"phase": "DEPLOY",
		"phaseLabel": "Kỹ năng Dàn Trận",
		"portraitPath": "res://assets/commanders/tran_dai_nghia.jpg",
		"faceRect": Rect2(0.16, 0.02, 0.68, 0.68),
		"voicePrefix": "tran_dai_nghia",
		"accentColor": Color("#FACC15"),
		"hullColor": Color("#DCE3E8"),
		"deckColor": Color("#384754"),
		"secondaryColor": Color("#DA251D"),
		"trimColor": Color("#FFCD00"),
		"frameStyle": "bamboo",
		"frameWoodColor": Color("#8A6E3E"),
		"frameWoodRoughness": 0.62,
		"frameTrimColor": Color("#A88240"),
		"quote": "\"Mọi hải trình của địch đều đã nằm trong thiên la địa võng.\"",
		"description": "Đặt 6 bẫy cảm biến 1x1 lên bàn đối phương khi dàn trận. Ô có đơn vị địch xếp vào sẽ lập tức phát sáng báo vị trí (kể cả khi địch Di Tản vào).",
		"stats": {"difficulty": "Trung bình", "difficultyStars": 3, "attack": 86, "defense": 76, "tactics": 94}
	},
	"EVACUATOR": {
		"id": "EVACUATOR",
		"name": "Akira Sato",
		"title": "Bậc Thầy Cơ Động",
		"faction": "Hải Quân Thái Bình Dương",
		"skillName": "Di Tản",
		"phase": "BATTLE",
		"phaseLabel": "Chủ Động Trong Trận",
		"portraitPath": "res://assets/commanders/akira_sato.jpg",
		"faceRect": Rect2(0.16, 0.02, 0.68, 0.68),
		"voicePrefix": "akira_sato",
		"accentColor": Color("#FF595E"),
		"hullColor": Color("#C7D1DA"),
		"deckColor": Color("#4B5966"),
		"secondaryColor": Color("#B83238"),
		"trimColor": Color("#36E0C8"),
		"frameStyle": "wood",
		"frameWoodColor": Color("#635042"),
		"frameWoodRoughness": 0.74,
		"frameTrimColor": Color("#7F7264"),
		"quote": "\"Không kẻ địch nào khóa được tọa độ của hạm đội ta!\"",
		"description": "Di dời 1 đơn vị chưa chìm (kể cả đã trúng đạn) sang vị trí chưa bị bắn, xóa dấu vết đạn cũ và tạm ẩn vết trúng đạn cho tới khi bị bắn trúng lại.",
		"stats": {"difficulty": "Khó", "difficultyStars": 4, "attack": 70, "defense": 95, "tactics": 92}
	},
	"SONAR": {
		"id": "SONAR",
		"name": "Lyra Chen",
		"title": "Mắt Thần Sonar",
		"faction": "Biệt Đội Trinh Sát Viễn Đông",
		"skillName": "Quét Sonar",
		"phase": "BATTLE",
		"phaseLabel": "Chủ Động Trong Trận",
		"portraitPath": "res://assets/commanders/lyra_chen.jpg",
		"faceRect": Rect2(0.16, 0.02, 0.68, 0.68),
		"voicePrefix": "lyra_chen",
		"accentColor": Color("#FFD166"),
		"hullColor": Color("#C7BDA4"),
		"deckColor": Color("#6B5F4C"),
		"secondaryColor": Color("#B8893A"),
		"trimColor": Color("#F2C94C"),
		"frameStyle": "wood",
		"frameWoodColor": Color("#9A5B4B"),
		"frameWoodRoughness": 0.62,
		"frameTrimColor": Color("#DEC074"),
		"quote": "\"Sóng âm đã khóa mục tiêu. Khai hỏa chính xác!\"",
		"description": "Gọi phi cơ AWACS quét Sonar phát hiện chính xác mọi ô có đơn vị địch trong vùng 3x3 mà không mất lượt bắn.",
		"stats": {"difficulty": "Dễ", "difficultyStars": 2, "attack": 95, "defense": 68, "tactics": 84}
	},
	"FOG": {
		"id": "FOG",
		"name": "Viktor Krane",
		"title": "Bóng Đêm Bắc Cực",
		"faction": "Hạm Đội Bắc Băng Dương",
		"skillName": "Sương Mù",
		"phase": "BATTLE",
		"phaseLabel": "Chủ Động Trong Trận",
		"portraitPath": "res://assets/commanders/viktor_krane.jpg",
		"faceRect": Rect2(0.15, 0.03, 0.70, 0.70),
		"voicePrefix": "viktor_krane",
		"accentColor": Color("#FF7A00"),
		"hullColor": Color("#CFD9E0"),
		"deckColor": Color("#556673"),
		"secondaryColor": Color("#C94C18"),
		"trimColor": Color("#74C7EC"),
		"frameStyle": "wood",
		"frameWoodColor": Color("#7E878E"),
		"frameWoodRoughness": 0.78,
		"frameTrimColor": Color("#A3B2BE"),
		"quote": "\"Giữa màn sương Bắc Cực, pháo binh của chúng chỉ là kẻ mù.\"",
		"description": "Tung Sương Mù Bắc Cực che khuất mọi dấu vết trên radar địch và làm đường đạn đối phương bị lệch sang ô ngẫu nhiên trong 2 lượt.",
		"stats": {"difficulty": "Dễ", "difficultyStars": 2, "attack": 74, "defense": 90, "tactics": 86}
	}
}

const COMMANDER_ORDER := ["SPLITTER", "PHANTOM", "TRAPPER", "EVACUATOR", "SONAR", "FOG"]

static func get_commander(cmd_id: String) -> Dictionary:
	if COMMANDERS.has(cmd_id):
		return COMMANDERS[cmd_id]
	return COMMANDERS["SPLITTER"]

static func coord_label(x: int, y: int) -> String:
	if x < 0 or x >= GRID_SIZE or y < 0 or y >= GRID_SIZE:
		return "??"
	return "%s%s" % [COL_LABELS[x], ROW_LABELS[y]]
