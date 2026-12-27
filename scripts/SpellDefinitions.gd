class_name SpellDefinitions
extends RefCounted

const SEALS: Array[Dictionary] = [
	{
		"id": 0,
		"key": "force",
		"name": "KUVVET",
		"short": "İtme / Kinetik",
		"symbol": "·",
		"color": Color("#38bdf8"),
		"hex": "#38bdf8",
	},
	{
		"id": 1,
		"key": "flame",
		"name": "ALEV",
		"short": "Yakma / Patlama",
		"symbol": "·",
		"color": Color("#f97316"),
		"hex": "#f97316",
	},
	{
		"id": 2,
		"key": "shock",
		"name": "ŞOK",
		"short": "Yıldırım / Zincir",
		"symbol": "·",
		"color": Color("#facc15"),
		"hex": "#facc15",
	},
	{
		"id": 3,
		"key": "shadow",
		"name": "GÖLGE",
		"short": "Çekim / Vakum",
		"symbol": "·",
		"color": Color("#14b8a6"),
		"hex": "#14b8a6",
	},
]

const REACTIONS: Dictionary = {
	"overload": {
		"title": "AŞIRI YÜK!",
		"color": Color("#fb923c"),
		"radius": 5.2,
		"damage": 42.0,
		"knockback": 18.0,
		"hitstop": 0.032,
	},
	"shatter": {
		"title": "PARÇALANMA!",
		"color": Color("#7dd3fc"),
		"radius": 4.2,
		"damage_mult": 1.75,
		"hitstop": 0.036,
	},
	"eclipse": {
		"title": "TUTULMA!",
		"color": Color("#e879f9"),
		"pull_radius": 6.4,
		"burn_dps": 14.0,
		"burn_duration": 4.0,
		"hitstop": 0.030,
	},
	"arc_launch": {
		"title": "ARK FIRTINA!",
		"color": Color("#fde047"),
		"chain_count": 2,
		"damage": 30.0,
		"stun_duration": 0.9,
		"hitstop": 0.028,
	},
}

const BASE_SPELLS: Dictionary = {
	"0-0": {
		"id": "kinetic_wave",
		"pair": [0, 0],
		"name": "Kinetik Dalga",
		"archetype": "İTME + YANSITMA",
		"short": "Geniş şok duvarı · düşman mermilerini yansıtır",
		"delivery": "wave",
		"color": Color("#38bdf8"),
		"secondary": Color("#e0f2fe"),
		"hex": "#38bdf8",
		"damage": 36.0,
		"range": 14.0,
		"cone_angle": 0.78,
		"knockback": 22.0,
		"aoe_radius": 2.8,
		"burn_dps": 0.0,
		"burn_duration": 0.0,
		"chain_count": 0,
		"pull_radius": 0.0,
		"pull_duration": 0.0,
		"zone_duration": 0.0,
		"stun_duration": 0.45,
		"pierce": true,
		"homing_count": 0,
		"speed": 28.0,
		"slow_factor": 0.0,
	},
	"1-1": {
		"id": "fireball",
		"pair": [1, 1],
		"name": "Ateş Topu",
		"archetype": "EĞRİ BOMBA + LAV",
		"short": "Eğri atışlı ateş küresi · 4.5s yanan lav havuzu bırakır",
		"delivery": "mortar",
		"color": Color("#f97316"),
		"secondary": Color("#ef4444"),
		"hex": "#f97316",
		"damage": 48.0,
		"range": 38.0,
		"cone_angle": 0.0,
		"knockback": 10.0,
		"aoe_radius": 4.8,
		"burn_dps": 12.0,
		"burn_duration": 4.0,
		"chain_count": 0,
		"pull_radius": 0.0,
		"pull_duration": 0.0,
		"zone_duration": 4.5,
		"stun_duration": 0.0,
		"pierce": false,
		"homing_count": 0,
		"speed": 22.0,
		"slow_factor": 0.0,
	},
	"2-2": {
		"id": "chain_lightning",
		"pair": [2, 2],
		"name": "Zincir Yıldırım",
		"archetype": "ÇATALLI TESLA AĞI",
		"short": "5 düşmana sıçrayan çatallı yıldırım + canlı elektrik bağı",
		"delivery": "chain",
		"color": Color("#facc15"),
		"secondary": Color("#38bdf8"),
		"hex": "#facc15",
		"damage": 42.0,
		"range": 30.0,
		"cone_angle": 0.0,
		"knockback": 3.0,
		"aoe_radius": 0.0,
		"burn_dps": 0.0,
		"burn_duration": 0.0,
		"chain_count": 5,
		"pull_radius": 0.0,
		"pull_duration": 0.0,
		"zone_duration": 0.0,
		"stun_duration": 0.70,
		"pierce": false,
		"homing_count": 0,
		"speed": 0.0,
		"slow_factor": 0.0,
	},
	"3-3": {
		"id": "void_orb",
		"pair": [3, 3],
		"name": "Boşluk Küresi",
		"archetype": "YÜRÜYEN KARA DELİK",
		"short": "Arenada ilerleyip düşmanları peşinden sürükleyen kara delik",
		"delivery": "travelling_vortex",
		"color": Color("#14b8a6"),
		"secondary": Color("#a855f7"),
		"hex": "#14b8a6",
		"damage": 26.0,
		"range": 28.0,
		"cone_angle": 0.0,
		"knockback": -10.0,
		"aoe_radius": 4.5,
		"burn_dps": 14.0,
		"burn_duration": 3.2,
		"chain_count": 0,
		"pull_radius": 8.4,
		"pull_duration": 3.6,
		"zone_duration": 3.6,
		"stun_duration": 0.25,
		"pierce": false,
		"homing_count": 0,
		"speed": 5.8,
		"slow_factor": 0.45,
	},
	"0-1": {
		"id": "magma_lance",
		"pair": [0, 1],
		"name": "Magma Mızrağı",
		"archetype": "DELİCİ MIZRAK",
		"short": "74 m/s erimiş 3B mızrak · tüm hattı deler ve havada iz bırakır",
		"delivery": "lance",
		"color": Color("#fb923c"),
		"secondary": Color("#fef08a"),
		"hex": "#fb923c",
		"damage": 64.0,
		"range": 42.0,
		"cone_angle": 0.0,
		"knockback": 16.0,
		"aoe_radius": 2.2,
		"burn_dps": 10.0,
		"burn_duration": 3.5,
		"chain_count": 0,
		"pull_radius": 0.0,
		"pull_duration": 0.0,
		"zone_duration": 0.0,
		"stun_duration": 0.30,
		"pierce": true,
		"homing_count": 0,
		"speed": 74.0,
		"slow_factor": 0.0,
	},
	"0-2": {
		"id": "storm_hammer",
		"pair": [0, 2],
		"name": "Fırtına Çekici",
		"archetype": "GÖKTEN YILDIRIM",
		"short": "Nişan noktasına gökten yıldırım sütunu indirir · havaya savurur",
		"delivery": "sky_hammer",
		"color": Color("#7dd3fc"),
		"secondary": Color("#facc15"),
		"hex": "#7dd3fc",
		"damage": 52.0,
		"range": 34.0,
		"cone_angle": 0.0,
		"knockback": 14.0,
		"aoe_radius": 5.4,
		"burn_dps": 0.0,
		"burn_duration": 0.0,
		"chain_count": 2,
		"pull_radius": 0.0,
		"pull_duration": 0.0,
		"zone_duration": 0.0,
		"stun_duration": 1.25,
		"pierce": false,
		"homing_count": 0,
		"speed": 0.0,
		"slow_factor": 0.0,
	},
	"0-3": {
		"id": "gravity_crush",
		"pair": [0, 3],
		"name": "Yerçekimi Ezmesi",
		"archetype": "KALDIR & YERE ÇARP",
		"short": "Düşmanları havaya kaldırır, toplar ve şiddetle yere çarpar",
		"delivery": "gravity_crush",
		"color": Color("#2dd4bf"),
		"secondary": Color("#38bdf8"),
		"hex": "#2dd4bf",
		"damage": 50.0,
		"range": 30.0,
		"cone_angle": 0.0,
		"knockback": 4.0,
		"aoe_radius": 6.2,
		"burn_dps": 0.0,
		"burn_duration": 0.0,
		"chain_count": 0,
		"pull_radius": 7.6,
		"pull_duration": 0.55,
		"zone_duration": 0.0,
		"stun_duration": 0.75,
		"pierce": false,
		"homing_count": 0,
		"speed": 0.0,
		"slow_factor": 0.65,
	},
	"1-2": {
		"id": "plasma_beam",
		"pair": [1, 2],
		"name": "Plazma Işını",
		"archetype": "ÇİFT SARMAL IŞIN",
		"short": "1.15s nişangâhı takip eden sarmal termal plazma ışını",
		"delivery": "beam",
		"color": Color("#fde047"),
		"secondary": Color("#f97316"),
		"hex": "#fde047",
		"damage": 22.0,
		"range": 34.0,
		"cone_angle": 0.0,
		"knockback": 2.0,
		"aoe_radius": 1.7,
		"burn_dps": 9.0,
		"burn_duration": 2.5,
		"chain_count": 2,
		"pull_radius": 0.0,
		"pull_duration": 0.0,
		"zone_duration": 0.0,
		"stun_duration": 0.15,
		"pierce": true,
		"homing_count": 0,
		"speed": 0.0,
		"slow_factor": 0.0,
	},
	"1-3": {
		"id": "infernal_seed",
		"pair": [1, 3],
		"name": "Cehennem Tohumu",
		"archetype": "BULAŞICI LANET",
		"short": "Hedefe yapışıp etrafı çeker, patlar ve ölünce diğerine sıçrar",
		"delivery": "seed",
		"color": Color("#f43f5e"),
		"secondary": Color("#f97316"),
		"hex": "#f43f5e",
		"damage": 70.0,
		"range": 36.0,
		"cone_angle": 0.0,
		"knockback": 10.0,
		"aoe_radius": 5.8,
		"burn_dps": 13.0,
		"burn_duration": 4.0,
		"chain_count": 0,
		"pull_radius": 6.8,
		"pull_duration": 1.4,
		"zone_duration": 0.0,
		"stun_duration": 0.35,
		"pierce": false,
		"homing_count": 1,
		"speed": 34.0,
		"slow_factor": 0.25,
	},
	"2-3": {
		"id": "shadow_spark",
		"pair": [2, 3],
		"name": "Gölge Kıvılcımı",
		"archetype": "5 KAVİSLİ HANÇER",
		"short": "Yanlardan kavisli dalan 5 güdümlü gölge yıldırım hançeri",
		"delivery": "swarm",
		"color": Color("#5eead4"),
		"secondary": Color("#facc15"),
		"hex": "#5eead4",
		"damage": 24.0,
		"range": 34.0,
		"cone_angle": 0.0,
		"knockback": 2.0,
		"aoe_radius": 1.5,
		"burn_dps": 0.0,
		"burn_duration": 0.0,
		"chain_count": 1,
		"pull_radius": 2.2,
		"pull_duration": 0.3,
		"zone_duration": 0.0,
		"stun_duration": 0.35,
		"pierce": false,
		"homing_count": 5,
		"speed": 26.0,
		"slow_factor": 0.0,
	},
}

const SIGNATURE_FUSIONS: Dictionary = {
	"fireball+void_orb": {
		"id": "supernova",
		"name": "SÜPERNOVA",
		"combo_tag": "Vakum + Kaldır + Süpernova + Lav",
		"short": "Düşmanları havaya vakumlar, ardından lav kraterli dev patlama!",
		"delivery": "supernova",
		"payloads": ["mortar", "gravity_crush"],
		"color": Color("#fb7185"),
		"secondary": Color("#f97316"),
		"hex": "#fb7185",
		"damage": 145.0,
		"range": 32.0,
		"cone_angle": 0.0,
		"aoe_radius": 9.2,
		"pull_radius": 11.0,
		"pull_duration": 1.1,
		"zone_duration": 5.2,
		"burn_dps": 18.0,
		"burn_duration": 5.0,
		"knockback": 24.0,
		"chain_count": 0,
		"stun_duration": 0.95,
		"pierce": false,
		"homing_count": 0,
		"speed": 20.0,
		"slow_factor": 0.5,
	},
	"chain_lightning+kinetic_wave": {
		"id": "storm_wall",
		"name": "FIRTINA DUVARI",
		"combo_tag": "İkiz Şok Duvarı + Sürekli Tesla Ağı",
		"short": "Dev elektrikli şok duvarı mermileri yansıtıp zincir yıldırımla yakar!",
		"delivery": "wave",
		"payloads": ["chain"],
		"color": Color("#bae6fd"),
		"secondary": Color("#facc15"),
		"hex": "#bae6fd",
		"damage": 100.0,
		"range": 18.0,
		"cone_angle": 1.05,
		"aoe_radius": 4.8,
		"knockback": 28.0,
		"chain_count": 7,
		"stun_duration": 1.15,
		"burn_dps": 0.0,
		"burn_duration": 0.0,
		"pull_radius": 0.0,
		"pull_duration": 0.0,
		"zone_duration": 0.0,
		"pierce": true,
		"homing_count": 0,
		"speed": 30.0,
		"slow_factor": 0.0,
	},
	"chain_lightning+void_orb": {
		"id": "dark_tempest",
		"name": "KARA FIRTINA",
		"combo_tag": "Yürüyen Kara Delik + Zincir Yıldırım",
		"short": "Arenada yürüyüp düşmanları çeken kara delik sürekli yıldırım saçar!",
		"delivery": "travelling_vortex",
		"payloads": ["chain"],
		"color": Color("#facc15"),
		"secondary": Color("#14b8a6"),
		"hex": "#facc15",
		"damage": 88.0,
		"range": 30.0,
		"cone_angle": 0.0,
		"aoe_radius": 6.8,
		"pull_radius": 10.4,
		"pull_duration": 3.8,
		"zone_duration": 3.8,
		"chain_count": 6,
		"burn_dps": 20.0,
		"burn_duration": 3.5,
		"stun_duration": 0.9,
		"knockback": -14.0,
		"pierce": false,
		"homing_count": 0,
		"speed": 6.0,
		"slow_factor": 0.6,
	},
	"fireball+fireball": {
		"id": "solar_meteor",
		"name": "GÜNEŞ METEORU",
		"combo_tag": "Gökten Dev Meteor + Lav Krateri",
		"short": "Gökyüzünden çapraz inen dev güneş meteoru tüm alanı lavla kaplar!",
		"delivery": "meteor",
		"payloads": ["mortar"],
		"color": Color("#fb923c"),
		"secondary": Color("#fef08a"),
		"hex": "#fb923c",
		"damage": 162.0,
		"range": 34.0,
		"cone_angle": 0.0,
		"aoe_radius": 10.0,
		"pull_radius": 0.0,
		"pull_duration": 0.0,
		"zone_duration": 5.5,
		"burn_dps": 24.0,
		"burn_duration": 6.0,
		"knockback": 24.0,
		"chain_count": 0,
		"stun_duration": 0.8,
		"pierce": false,
		"homing_count": 0,
		"speed": 26.0,
		"slow_factor": 0.0,
	},
	"magma_lance+plasma_beam": {
		"id": "ancient_ruin_beam",
		"name": "KADİM YIKIM IŞINI",
		"combo_tag": "Dev Sarmal Işın + Delici Mızrak Salvosu",
		"short": "Dev çift sarmal ışın ateşlenirken ardı ardına erimiş mızraklar fırlatır!",
		"delivery": "beam",
		"payloads": ["lance"],
		"color": Color("#fef08a"),
		"secondary": Color("#f97316"),
		"hex": "#fef08a",
		"damage": 46.0,
		"range": 40.0,
		"cone_angle": 0.0,
		"aoe_radius": 3.0,
		"knockback": 18.0,
		"burn_dps": 18.0,
		"burn_duration": 4.0,
		"chain_count": 4,
		"pull_radius": 0.0,
		"pull_duration": 0.0,
		"zone_duration": 0.0,
		"stun_duration": 0.5,
		"pierce": true,
		"homing_count": 0,
		"speed": 74.0,
		"slow_factor": 0.0,
	},
	"plasma_beam+plasma_beam": {
		"id": "hyper_plasma",
		"name": "GÜNEŞ MIZRAĞI IŞINI",
		"combo_tag": "Çift Güneş Işını + Lav Çizgisi",
		"short": "Devasa çift plazma ışını değdiği her noktada lav havuzu yakar!",
		"delivery": "beam",
		"payloads": ["mortar"],
		"color": Color("#fde047"),
		"secondary": Color("#ef4444"),
		"hex": "#fde047",
		"damage": 48.0,
		"range": 40.0,
		"cone_angle": 0.0,
		"aoe_radius": 2.9,
		"knockback": 10.0,
		"burn_dps": 20.0,
		"burn_duration": 4.0,
		"chain_count": 5,
		"pull_radius": 0.0,
		"pull_duration": 0.0,
		"zone_duration": 4.2,
		"stun_duration": 0.4,
		"pierce": true,
		"homing_count": 0,
		"speed": 0.0,
		"slow_factor": 0.0,
	},
	"chain_lightning+fireball": {
		"id": "lightning_inferno",
		"name": "YILDIRIM CEHENNEMİ",
		"combo_tag": "Eğri Ateş Bombası + Elektrikli Lav Havuzu",
		"short": "Çarpınca dev lav havuzu açar ve 6 düşmana yanan yıldırım sıçratır!",
		"delivery": "mortar",
		"payloads": ["chain"],
		"color": Color("#f59e0b"),
		"secondary": Color("#fef08a"),
		"hex": "#f59e0b",
		"damage": 124.0,
		"range": 38.0,
		"cone_angle": 0.0,
		"aoe_radius": 7.4,
		"burn_dps": 18.0,
		"burn_duration": 4.5,
		"chain_count": 6,
		"stun_duration": 1.0,
		"knockback": 16.0,
		"pull_radius": 0.0,
		"pull_duration": 0.0,
		"zone_duration": 5.0,
		"pierce": false,
		"homing_count": 0,
		"speed": 24.0,
		"slow_factor": 0.0,
	},
	"gravity_crush+kinetic_wave": {
		"id": "tectonic_collapse",
		"name": "TEKTONİK ÇÖKÜŞ",
		"combo_tag": "Kaldır-Ez + 3 Sismik Şok Halkası",
		"short": "Düşmanları havaya kaldırıp yere çarpar ve 3 şok halkası yayar!",
		"delivery": "gravity_crush",
		"payloads": ["wave_nova"],
		"color": Color("#38bdf8"),
		"secondary": Color("#14b8a6"),
		"hex": "#38bdf8",
		"damage": 122.0,
		"range": 30.0,
		"cone_angle": 0.0,
		"aoe_radius": 8.6,
		"pull_radius": 10.4,
		"pull_duration": 0.65,
		"zone_duration": 0.0,
		"knockback": 32.0,
		"stun_duration": 1.4,
		"slow_factor": 0.7,
		"burn_dps": 0.0,
		"burn_duration": 0.0,
		"chain_count": 0,
		"pierce": true,
		"homing_count": 0,
		"speed": 24.0,
	},
	"infernal_seed+shadow_spark": {
		"id": "soul_harvest",
		"name": "RUH HASADI",
		"combo_tag": "6 Kavisli Hançer + Çoklu Lanet Tohumu",
		"short": "6 karanlık hançer isabet ettiği her düşmana bulaşıcı tohum eker!",
		"delivery": "swarm",
		"payloads": ["seed"],
		"color": Color("#fb7185"),
		"secondary": Color("#14b8a6"),
		"hex": "#fb7185",
		"damage": 58.0,
		"range": 34.0,
		"cone_angle": 0.0,
		"aoe_radius": 4.8,
		"homing_count": 6,
		"chain_count": 3,
		"burn_dps": 16.0,
		"burn_duration": 4.5,
		"pull_radius": 5.5,
		"pull_duration": 1.0,
		"zone_duration": 0.0,
		"stun_duration": 0.5,
		"knockback": 6.0,
		"pierce": false,
		"speed": 26.0,
		"slow_factor": 0.3,
	},
	"magma_lance+storm_hammer": {
		"id": "volcanic_thunder",
		"name": "VOLKANİK GÖK GÜRÜLTÜSÜ",
		"combo_tag": "Delici Mızrak + 5 Sıralı Gök Yıldırımı",
		"short": "Delici mızrak boyunca gökten 5 ardışık yıldırım sütunu indirir!",
		"delivery": "lance",
		"payloads": ["sky_hammer_line"],
		"color": Color("#fb923c"),
		"secondary": Color("#facc15"),
		"hex": "#fb923c",
		"damage": 134.0,
		"range": 42.0,
		"cone_angle": 0.0,
		"aoe_radius": 6.4,
		"knockback": 26.0,
		"chain_count": 5,
		"burn_dps": 16.0,
		"burn_duration": 4.0,
		"stun_duration": 1.5,
		"pull_radius": 0.0,
		"pull_duration": 0.0,
		"zone_duration": 0.0,
		"pierce": true,
		"homing_count": 0,
		"speed": 74.0,
		"slow_factor": 0.0,
	},
	"void_orb+void_orb": {
		"id": "abyss_singularity",
		"name": "HİÇLİK TEKİLLİĞİ",
		"combo_tag": "Dev Kara Delik + Çift Çekim Ezmesi",
		"short": "Arenayı büken yürüyen dev kara delik sonunda herkesi yere çarpar!",
		"delivery": "travelling_vortex",
		"payloads": ["gravity_crush"],
		"color": Color("#0d9488"),
		"secondary": Color("#f43f5e"),
		"hex": "#0d9488",
		"damage": 62.0,
		"range": 30.0,
		"cone_angle": 0.0,
		"aoe_radius": 7.2,
		"pull_radius": 13.5,
		"pull_duration": 4.2,
		"zone_duration": 4.2,
		"burn_dps": 26.0,
		"burn_duration": 4.2,
		"knockback": -18.0,
		"stun_duration": 0.7,
		"chain_count": 0,
		"pierce": false,
		"homing_count": 0,
		"speed": 5.2,
		"slow_factor": 0.75,
	},
	"chain_lightning+shadow_spark": {
		"id": "eclipse_arcs",
		"name": "TUTULMA ARKLARI",
		"combo_tag": "7 Gölge Hançeri + Canlı Yıldırım Ağı",
		"short": "7 kavisli gölge hançeri vurduğu düşmanları elektrik ağıyla bağlar!",
		"delivery": "swarm",
		"payloads": ["chain"],
		"color": Color("#fde047"),
		"secondary": Color("#2dd4bf"),
		"hex": "#fde047",
		"damage": 50.0,
		"range": 34.0,
		"cone_angle": 0.0,
		"aoe_radius": 2.5,
		"homing_count": 7,
		"chain_count": 5,
		"pull_radius": 3.5,
		"pull_duration": 0.5,
		"zone_duration": 0.0,
		"stun_duration": 0.85,
		"burn_dps": 0.0,
		"burn_duration": 0.0,
		"knockback": 4.0,
		"pierce": false,
		"speed": 27.0,
		"slow_factor": 0.25,
	},
}

const UPGRADES: Array[Dictionary] = [
	{
		"id": "fusion_power",
		"tag": "BİRLEŞİM",
		"name": "Kadim Rezonans",
		"desc": "F ile yapılan Kombine Büyülerin hasarı +%35 ve patlama alanı +%18 artar.",
	},
	{
		"id": "chain_boost",
		"tag": "ŞOK MÜHRÜ",
		"name": "Fırtına İletkeni",
		"desc": "Zincir Yıldırım ve şok büyülerine +2 sıçrama hedefi ve +%15 büyü hasarı.",
	},
	{
		"id": "burn_spread",
		"tag": "ALEV MÜHRÜ",
		"name": "Kor Ateş",
		"desc": "Tüm yanma hasarları +%50 artar ve patlama çapı +%20 büyür.",
	},
	{
		"id": "vortex_pull",
		"tag": "GÖLGE MÜHRÜ",
		"name": "Derin Girdap",
		"desc": "Boşluk Küresi ve çekim büyülerinin vakum yarıçapı +%35 artar.",
	},
	{
		"id": "wall_slam",
		"tag": "KUVVET MÜHRÜ",
		"name": "Sarsıcı İtme",
		"desc": "İtme gücü +%40 artar, duvara/sütuna çarpan düşmanlar +45 ek hasar alır.",
	},
	{
		"id": "vitality_heal",
		"tag": "YAŞAM",
		"name": "Ruh Şifası",
		"desc": "Maksimum can +25 artar, tüm can yenilenir ve hareket hızı +%12 artar.",
	},
	{
		"id": "quick_seal",
		"tag": "ÇEVİKLİK",
		"name": "Hızlı Mühürleme",
		"desc": "Atılma (Dash) bekleme süresi %30 kısalır ve tüm büyü hasarı +%20 artar.",
	},
]


static func pair_key(a: int, b: int) -> String:
	return "%d-%d" % [mini(a, b), maxi(a, b)]


static func str_pair_key(a: String, b: String) -> String:
	return "%s+%s" % [a, b] if a <= b else "%s+%s" % [b, a]


static func get_base_spell(seal_a: int, seal_b: int) -> Dictionary:
	var key := pair_key(seal_a, seal_b)
	if BASE_SPELLS.has(key):
		return BASE_SPELLS[key].duplicate(true)
	return BASE_SPELLS["0-0"].duplicate(true)


static func get_primary_element(spell: Dictionary) -> String:
	if spell.has("element"):
		return String(spell["element"])
	var sp_id := String(spell.get("id", ""))
	match sp_id:
		"kinetic_wave", "gravity_crush", "storm_wall", "tectonic_collapse":
			return "force"
		"fireball", "magma_lance", "infernal_seed", "solar_meteor", "supernova", "ancient_ruin_beam":
			return "flame"
		"chain_lightning", "storm_hammer", "plasma_beam", "hyper_plasma", "lightning_inferno", "volcanic_thunder":
			return "shock"
		"void_orb", "shadow_spark", "dark_tempest", "abyss_singularity", "soul_harvest", "eclipse_arcs":
			return "shadow"
	var pair_val: Variant = spell.get("pair", null)
	if pair_val is Array and (pair_val as Array).size() > 0:
		var sid := posmod(int((pair_val as Array)[0]), 4)
		return String(SEALS[sid]["key"])
	if float(spell.get("burn_dps", 0.0)) > 0.0:
		return "flame"
	if int(spell.get("chain_count", 0)) > 0:
		return "shock"
	if float(spell.get("pull_radius", 0.0)) > 0.0:
		return "shadow"
	return "force"


const MODIFIER_BY_ID: Dictionary = {
	"kinetic_wave": "KİNETİK",
	"fireball": "ALEVLİ",
	"chain_lightning": "ŞİMŞEK",
	"void_orb": "HİÇLİK",
	"magma_lance": "MAGMA",
	"storm_hammer": "FIRTINA",
	"gravity_crush": "ÇEKİM",
	"plasma_beam": "PLAZMA",
	"infernal_seed": "CEHENNEM",
	"shadow_spark": "GÖLGE",
}

const HEAD_BY_ID: Dictionary = {
	"kinetic_wave": "ŞOK DALGASI",
	"fireball": "ATEŞ KÜRESİ",
	"chain_lightning": "YILDIRIM AĞI",
	"void_orb": "GİRDABI",
	"magma_lance": "MIZRAĞI",
	"storm_hammer": "ÇEKİCİ",
	"gravity_crush": "EZMESİ",
	"plasma_beam": "IŞINI",
	"infernal_seed": "TOHUMU",
	"shadow_spark": "HANÇERLERİ",
}


static func compose_fusion_spell(spell_a: Dictionary, spell_b: Dictionary) -> Dictionary:
	var sig_key := str_pair_key(spell_a["id"], spell_b["id"])
	if SIGNATURE_FUSIONS.has(sig_key):
		var out: Dictionary = SIGNATURE_FUSIONS[sig_key].duplicate(true)
		out["is_signature"] = true
		out["parents"] = [spell_a["id"], spell_b["id"]]
		out["element"] = get_primary_element(out)
		return out

	var col_a: Color = spell_a["color"]
	var col_b: Color = spell_b["color"]
	var blended := col_a.lerp(col_b, 0.5)

	var id_a := String(spell_a["id"])
	var id_b := String(spell_b["id"])
	var is_double := (id_a == id_b)
	var fused_name: String
	if is_double:
		fused_name = ("YÜCE %s" % String(spell_a["name"])).to_upper()
	else:
		var mod_word: String = String(MODIFIER_BY_ID.get(id_a, String(spell_a["name"]).split(" ")[0])).to_upper()
		var head_word: String = String(HEAD_BY_ID.get(id_b, String(spell_b["name"]))).to_upper()
		fused_name = "%s %s" % [mod_word, head_word]

	var del_a := String(spell_a["delivery"])
	var del_b := String(spell_b["delivery"])
	var delivery := del_a
	var payloads: Array[String] = []
	if (del_a == "mortar" and del_b == "travelling_vortex") or (del_b == "mortar" and del_a == "travelling_vortex"):
		delivery = "supernova"
		payloads = ["mortar", "gravity_crush"]
	else:
		delivery = del_a
		payloads = [del_b]

	var dmg_base := (float(spell_a["damage"]) + float(spell_b["damage"])) * (1.42 if is_double else 1.25)
	var final_dmg := dmg_base
	if delivery == "beam":
		final_dmg = dmg_base * 0.42
	elif delivery == "swarm":
		final_dmg = dmg_base * 0.46

	var total_burn := float(spell_a.get("burn_dps", 0.0)) + float(spell_b.get("burn_dps", 0.0))
	var total_chain := int(spell_a.get("chain_count", 0)) + int(spell_b.get("chain_count", 0))
	var arch_a := String(spell_a.get("archetype", spell_a["name"]))
	var arch_b := String(spell_b.get("archetype", spell_b["name"]))

	var res := {
		"id": "fusion_%s" % sig_key,
		"is_signature": false,
		"is_double": is_double,
		"parents": [spell_a["id"], spell_b["id"]],
		"name": fused_name,
		"combo_tag": ("2× %s" % arch_a) if is_double else ("%s + %s" % [arch_a, arch_b]),
		"short": "%s + %s çift fazlı birleşim" % [spell_a["name"], spell_b["name"]],
		"delivery": delivery,
		"payloads": payloads,
		"color": blended,
		"secondary": col_b,
		"hex": "#" + blended.to_html(false),
		"damage": roundf(final_dmg),
		"range": maxf(maxf(float(spell_a.get("range", 24.0)), float(spell_b.get("range", 24.0))), 30.0),
		"cone_angle": maxf(maxf(float(spell_a.get("cone_angle", 0.0)), float(spell_b.get("cone_angle", 0.0))), 0.85),
		"aoe_radius": maxf(float(spell_a.get("aoe_radius", 0.0)), float(spell_b.get("aoe_radius", 0.0))) * 1.28 + 1.2,
		"burn_dps": roundf(total_burn * 1.15),
		"burn_duration": maxf(maxf(float(spell_a.get("burn_duration", 0.0)), float(spell_b.get("burn_duration", 0.0))), 3.5 if total_burn > 0.0 else 0.0),
		"chain_count": mini(8, total_chain + (1 if total_chain > 0 else 0)),
		"pull_radius": maxf(float(spell_a.get("pull_radius", 0.0)), float(spell_b.get("pull_radius", 0.0))) * 1.22,
		"pull_duration": maxf(float(spell_a.get("pull_duration", 0.0)), float(spell_b.get("pull_duration", 0.0))),
		"zone_duration": maxf(float(spell_a.get("zone_duration", 0.0)), float(spell_b.get("zone_duration", 0.0))),
		"stun_duration": minf(2.0, maxf(float(spell_a.get("stun_duration", 0.0)), float(spell_b.get("stun_duration", 0.0))) + 0.25),
		"knockback": maxf(float(spell_a.get("knockback", 0.0)), float(spell_b.get("knockback", 0.0))) * 1.25,
		"pierce": bool(spell_a.get("pierce", false) or spell_b.get("pierce", false)),
		"homing_count": mini(7, maxi(int(spell_a.get("homing_count", 0)), int(spell_b.get("homing_count", 0))) + (2 if delivery == "swarm" else 0)),
		"speed": maxf(float(spell_a.get("speed", 22.0)), float(spell_b.get("speed", 22.0))),
		"slow_factor": maxf(float(spell_a.get("slow_factor", 0.0)), float(spell_b.get("slow_factor", 0.0))),
	}
	res["element"] = get_primary_element(spell_a)
	return res


static func get_base_spell_list() -> Array[Dictionary]:
	var keys := ["0-0", "1-1", "2-2", "3-3", "0-1", "0-2", "0-3", "1-2", "1-3", "2-3"]
	var list: Array[Dictionary] = []
	for k in keys:
		list.append(BASE_SPELLS[k])
	return list


static func apply_upgrade(upgrade_id: String, stats: Dictionary, player: Node) -> void:
	match upgrade_id:
		"fusion_power":
			stats["fusion_damage_mult"] *= 1.35
			stats["aoe_mult"] *= 1.18
		"chain_boost":
			stats["extra_chains"] += 2
			stats["base_damage_mult"] *= 1.15
		"burn_spread":
			stats["burn_mult"] *= 1.5
			stats["aoe_mult"] *= 1.2
		"vortex_pull":
			stats["pull_mult"] *= 1.35
			stats["base_damage_mult"] *= 1.12
		"wall_slam":
			stats["knockback_mult"] *= 1.4
			stats["wall_slam_bonus"] += 45.0
		"vitality_heal":
			player.max_hp += 25.0
			player.hp = player.max_hp
			stats["move_speed_mult"] *= 1.12
		"quick_seal":
			stats["dash_cooldown_mult"] *= 0.7
			stats["base_damage_mult"] *= 1.2
