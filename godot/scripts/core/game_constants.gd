class_name GameConstants
extends RefCounted

const GRID_SIZE := 10
const COL_LABELS := ["A", "B", "C", "D", "E", "F", "G", "H", "I", "J", "K", "L", "M", "N", "O", "P", "Q", "R", "S", "T", "U", "V", "W", "X", "Y", "Z"]
const ROW_LABELS := ["1", "2", "3", "4", "5", "6", "7", "8", "9", "10", "11", "12"]
const TOTAL_BASE_CELLS := 22
const TRAP_MAX_COUNT := 6

const TERRAIN_NONE := "NONE"
const TERRAIN_ICEBERG := "ICEBERG"

const MAP_CLASSIC_10X10 := "CLASSIC_10X10"
const MAP_CLASSIC_12X12 := "CLASSIC_12X12"
const MAP_FROZEN_SEA_12X26 := "FROZEN_SEA_12X26"
const DEFAULT_MAP_ID := MAP_CLASSIC_10X10

const MAPS := {
	"CLASSIC_10X10": {
		"id": "CLASSIC_10X10",
		"name": "Biển Cổ Điển 10×10",
		"nameEn": "Classic Sea 10×10",
		"subtitle": "Bản Đồ Mặc Định • Nhịp Độ Nhanh",
		"subtitleEn": "Default Arena • Fast-Paced",
		"description": "Hai bàn cờ 10×10 nguyên bản, giao tranh dồn dập, không có vật cản địa hình.",
		"descriptionEn": "The classic dual 10×10 naval grids with fast, tight engagements and no terrain obstacles.",
		"sizeLabel": "10 × 10",
		"gridWidth": 10,
		"gridHeight": 10,
		"seamless": false,
		"theme": "OCEAN",
		"icebergCells": 0,
		"accentColor": Color("#00F5D4")
	},
	"CLASSIC_12X12": {
		"id": "CLASSIC_12X12",
		"name": "Biển Mở 12×12",
		"nameEn": "Open Sea 12×12",
		"subtitle": "Chiến Trường Mở Rộng",
		"subtitleEn": "Expanded Naval Arena",
		"description": "Hai vùng biển 12×12 tách biệt, không gian giấu tàu rộng rãi, không có vật cản.",
		"descriptionEn": "Two separate 12×12 ocean grids with wider maneuvering room and no terrain obstacles.",
		"sizeLabel": "12 × 12",
		"gridWidth": 12,
		"gridHeight": 12,
		"seamless": false,
		"theme": "OCEAN",
		"icebergCells": 0,
		"accentColor": Color("#38BDF8")
	},
	"FROZEN_SEA_12X26": {
		"id": "FROZEN_SEA_12X26",
		"name": "Biển Băng 12×26",
		"nameEn": "Frozen Sea 12×26",
		"subtitle": "Chiến Tuyến Băng Giá Liền Mạch",
		"subtitleEn": "Seamless Arctic Frontline",
		"description": "Mặt biển 12×26 liền mạch (13×12 mỗi bên), chứa các tảng băng ngẫu nhiên (tổng 8 ô/bên) cản trở xếp đội hình và chặn đạn.",
		"descriptionEn": "A seamless 12×26 frozen sea (13×12 per side) with randomized icebergs (8 cells per side) blocking placement and fire.",
		"sizeLabel": "12 × 26",
		"gridWidth": 13,
		"gridHeight": 12,
		"seamless": true,
		"theme": "ARCTIC",
		"icebergCells": 8,
		"accentColor": Color("#7DD3FC")
	}
}

const MAP_ORDER := ["CLASSIC_10X10", "CLASSIC_12X12", "FROZEN_SEA_12X26"]

const MODE_ONLINE_PVP := "ONLINE_PVP"
const MODE_LOCAL_PVP := "LOCAL_PVP"
const MODE_PVE_AI := "PVE_AI"

const AMMO_STANDARD := "STANDARD"
const AMMO_CLUSTER := "CLUSTER"
const AMMO_RICOCHET := "RICOCHET"
const SKILL_FLARE := "FLARE"

const SCENE_SPLASH := "res://scenes/splash_scene.tscn"
const SCENE_MENU := "res://scenes/menu_scene.tscn"
const SCENE_LOBBY := "res://scenes/lobby_scene.tscn"
const SCENE_MAP_SELECT := "res://scenes/map_select_scene.tscn"
const SCENE_COMMANDER := "res://scenes/commander_scene.tscn"
const SCENE_DEPLOY := "res://scenes/deploy_scene.tscn"
const SCENE_BATTLE := "res://scenes/battle_scene.tscn"
const SCENE_RESULT := "res://scenes/result_scene.tscn"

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
	"description": "Mồi nhử 3 ô đánh lừa radar địch, khiến đối phương mất lượt khi bắn hạ"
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
		"language": "en",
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
		"story": "Từng là tổng công trình sư đóng tàu của Liên Minh Đại Tây Dương, Kael Vance chứng kiến cả một hạm đội thiết giáp bị xóa sổ chỉ vì đội hình quá cồng kềnh. Từ đống đổ nát ấy, ông thiết kế hệ thống khớp nối mô-đun cho phép chiến hạm tự tách đôi giữa biển khơi. Với Kael, một con tàu không bao giờ chỉ là mục tiêu cố định — nó là bài toán biến hình khiến mọi bản đồ radar địch đều trở nên vô nghĩa.",
		"stats": {"difficulty": "Trung bình", "difficultyStars": 3, "attack": 65, "defense": 86, "tactics": 90}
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
		"language": "fr",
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
		"description": "Thêm 1 Thuyền Ma dài 3 ô làm mồi nhử. Khi bị bắn vẫn báo TRÚNG, và khi cả 3 ô bị bắn hạ sẽ khiến đối phương MẤT LƯỢT.",
		"story": "Không ai rõ nguồn gốc của Vespera Noctis hay con tàu không cờ hiệu luôn xuất hiện giữa những đêm bão tố. Nàng nổi danh nhờ công nghệ phát xạ ảo ảnh từ đáy sâu, dựng nên những chiến hạm ma mang tín hiệu radar thật đến rợn người. Kẻ địch dồn toàn lực đánh chìm cái bóng ấy chỉ để nhận ra hệ thống ngắm bắn đã bị nhiễu loạn hoàn toàn, mất trọn nhịp tiến công trước khi hạm đội thật giáng đòn kết liễu.",
		"stats": {"difficulty": "Dễ", "difficultyStars": 2, "attack": 62, "defense": 92, "tactics": 90}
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
		"language": "vi",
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
		"story": "Mang trong mình tinh thần sáng tạo quân giới kiên cường, Trần Đại Nghĩa biến từng hải lý trên vùng biển đối phương thành một mạng lưới cảm biến thủy âm dày đặc. Không cần phô trương hỏa lực áp đảo, ông đọc trước mọi thói quen dàn quân của kẻ thù và giăng sẵn thiên la địa võng ngay từ phút đầu tiên. Hạm đội địch dù ẩn nấp kỹ lưỡng hay cố gắng di tản cũng khó lòng thoát khỏi mắt lưới đã định sẵn.",
		"stats": {"difficulty": "Trung bình", "difficultyStars": 3, "attack": 88, "defense": 64, "tactics": 94}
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
		"language": "ja",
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
		"story": "Trưởng thành từ những trận hải chiến chớp nhoáng nơi Thái Bình Dương đầy xoáy ngầm, Akira Sato tin rằng đứng yên đồng nghĩa với thất bại. Ông huấn luyện thủy thủ đoàn khả năng cắt neo, xóa dấu vết nhiệt và rút lui trong im lặng ngay cả khi thân tàu đã trúng đạn. Khi pháo binh đối phương tưởng chừng đã nắm chắc chiến thắng trong tầm tay, mục tiêu của họ chỉ còn lại mặt biển trống rỗng.",
		"stats": {"difficulty": "Khó", "difficultyStars": 4, "attack": 60, "defense": 96, "tactics": 92}
	},
	"SONAR": {
		"id": "SONAR",
		"name": "Tử Phi Linh",
		"title": "Mắt Thần Sonar",
		"faction": "Biệt Đội Trinh Sát Viễn Đông",
		"skillName": "Quét Sonar",
		"phase": "BATTLE",
		"phaseLabel": "Chủ Động Trong Trận",
		"portraitPath": "res://assets/commanders/lyra_chen.jpg",
		"faceRect": Rect2(0.16, 0.02, 0.68, 0.68),
		"voicePrefix": "lyra_chen",
		"language": "zh",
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
		"story": "Xuất thân là chuyên gia âm học hải dương hàng đầu của Biệt Đội Trinh Sát Viễn Đông, Tử Phi Linh có thể phân biệt tiếng chân vịt của từng lớp tàu qua hàng chục hải lý nước sâu. Kết hợp cùng phi đội AWACS tầm cao, cô biến đại dương mênh mông thành một bàn cờ trong suốt dưới làn sóng âm. Chỉ cần một nhịp quét chính xác, mọi chiến hạm địch đang ẩn mình đều hiện nguyên hình trước họng pháo.",
		"stats": {"difficulty": "Dễ", "difficultyStars": 2, "attack": 95, "defense": 62, "tactics": 86}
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
		"language": "ru",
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
		"description": "Phủ Sương Mù Bắc Cực che mờ radar & làm lệch đạn đối phương trong 2 lượt, đồng thời xóa sạch dấu vết đạn/trinh sát trong vùng 4x4 chỉ định trên bàn cờ ta.",
		"story": "Nhiều năm trấn giữ tuyến hải trình băng giá nơi cực Bắc đã tôi luyện Viktor Krane thành bậc thầy tác chiến trong điều kiện khắc nghiệt nhất. Ông phát triển hệ thống tạo màn sương hóa nhiệt kết hợp nhiễu điện từ, nuốt chửng mọi tín hiệu sonar lẫn pháo sáng trinh sát. Giữa cơn bão mù mịt do Viktor triệu hồi, hỏa lực mạnh nhất của kẻ thù cũng chỉ biết bắn lạc vào khoảng không vô định.",
		"stats": {"difficulty": "Trung bình", "difficultyStars": 3, "attack": 66, "defense": 94, "tactics": 88}
	}
}

const COMMANDER_ORDER := ["SPLITTER", "PHANTOM", "TRAPPER", "EVACUATOR", "SONAR", "FOG"]

static func get_commander(cmd_id: String) -> Dictionary:
	if COMMANDERS.has(cmd_id):
		return COMMANDERS[cmd_id]
	return COMMANDERS["SPLITTER"]

static func is_deploy_skill_commander(cmd_id: String) -> bool:
	return String(get_commander(cmd_id).get("phase", "")) == "DEPLOY"

static func is_battle_skill_commander(cmd_id: String) -> bool:
	return String(get_commander(cmd_id).get("phase", "")) == "BATTLE"

static func get_map(map_id: String) -> Dictionary:
	if MAPS.has(map_id):
		return MAPS[map_id]
	return MAPS[DEFAULT_MAP_ID]

static func coord_label(x: int, y: int, col_offset: int = 0) -> String:
	var ci := x + col_offset
	if ci < 0 or ci >= COL_LABELS.size() or y < 0 or y >= ROW_LABELS.size():
		return "??"
	return "%s%s" % [COL_LABELS[ci], ROW_LABELS[y]]
