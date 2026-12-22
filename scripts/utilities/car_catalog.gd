class_name CarCatalog
extends RefCounted

const CarSpritesScript: GDScript = preload("res://scripts/utilities/car_sprites.gd")
const DEFAULT_CAR_ID: String = "rally"
const CAR_ORDER: Array = ["rally", "buggy", "muscle", "armored", "formula", "drift_jdm", "police", "monster", "supercar", "hyper"]


static func get_all_ids() -> PackedStringArray:
	return PackedStringArray(CAR_ORDER)


static func is_valid_id(car_id: String) -> bool:
	return car_id in CAR_ORDER


static func get_car(car_id: String) -> Dictionary:
	match car_id:
		"buggy":
			return {
				"id": "buggy",
				"name": "DUNE BUGGY",
				"price": 200,
				"perk": "RAZOR TURNS + TIGHT LINE",
				"accent": Color(0.243, 0.537, 0.282, 1.0),
				"max_speed": 385.0,
				"boost_speed": 525.0,
				"accel": 960.0,
				"steer": 4.65,
				"grip": 5.0,
				"boost_grip": 6.2,
				"starts_with_shield": false,
				"stat_speed": 2,
				"stat_accel": 3,
				"stat_turn": 5,
				"stat_grip": 4,
			}
		"muscle":
			return {
				"id": "muscle",
				"name": "MUSCLE V8",
				"price": 475,
				"perk": "HIGH SPEED + WIDE DRIFT",
				"accent": Color(0.949, 0.788, 0.161, 1.0),
				"max_speed": 455.0,
				"boost_speed": 595.0,
				"accel": 1050.0,
				"steer": 4.05,
				"grip": 3.35,
				"boost_grip": 4.6,
				"starts_with_shield": false,
				"stat_speed": 5,
				"stat_accel": 4,
				"stat_turn": 4,
				"stat_grip": 2,
			}
		"armored":
			return {
				"id": "armored",
				"name": "ARMORED RIG",
				"price": 950,
				"perk": "STARTS EVERY RUN SHIELDED",
				"accent": Color(0.184, 0.431, 0.651, 1.0),
				"max_speed": 405.0,
				"boost_speed": 545.0,
				"accel": 920.0,
				"steer": 3.75,
				"grip": 5.1,
				"boost_grip": 6.2,
				"starts_with_shield": true,
				"stat_speed": 3,
				"stat_accel": 3,
				"stat_turn": 3,
				"stat_grip": 5,
			}
		"formula":
			return {
				"id": "formula",
				"name": "F1 INTERCEPTOR",
				"price": 1600,
				"perk": "TOP SPEED + QUICK ACCEL",
				"accent": Color(0.910, 0.416, 0.090, 1.0),
				"max_speed": 475.0,
				"boost_speed": 620.0,
				"accel": 1160.0,
				"steer": 4.4,
				"grip": 5.2,
				"boost_grip": 6.5,
				"starts_with_shield": false,
				"stat_speed": 5,
				"stat_accel": 5,
				"stat_turn": 4,
				"stat_grip": 5,
			}
		"drift_jdm":
			return {
				"id": "drift_jdm", "name": "DRIFT KING", "price": 2500,
				"perk": "BUTTERY WIDE DRIFT + FAST TURN",
				"accent": Color(0.961, 0.914, 0.800, 1.0),
				"max_speed": 445.0, "boost_speed": 595.0, "accel": 1080.0,
				"steer": 4.85, "grip": 2.95, "boost_grip": 4.4, "starts_with_shield": false,
				"stat_speed": 4, "stat_accel": 4, "stat_turn": 5, "stat_grip": 2,
			}
		"police":
			return {
				"id": "police", "name": "INTERCEPTOR PD", "price": 4000,
				"perk": "PURSUIT GRIP + STARTS SHIELDED",
				"accent": Color(0.243, 0.561, 0.922, 1.0),
				"max_speed": 440.0, "boost_speed": 585.0, "accel": 1060.0,
				"steer": 4.35, "grip": 5.4, "boost_grip": 6.6, "starts_with_shield": true,
				"stat_speed": 4, "stat_accel": 4, "stat_turn": 4, "stat_grip": 5,
			}
		"monster":
			return {
				"id": "monster", "name": "CRUSHER 4X4", "price": 6000,
				"perk": "HEAVY ARMOR + TURBO TORQUE",
				"accent": Color(0.910, 0.416, 0.090, 1.0),
				"max_speed": 430.0, "boost_speed": 605.0, "accel": 1180.0,
				"steer": 4.2, "grip": 5.5, "boost_grip": 6.7, "starts_with_shield": true,
				"stat_speed": 4, "stat_accel": 5, "stat_turn": 4, "stat_grip": 5,
			}
		"supercar":
			return {
				"id": "supercar", "name": "APEX GT", "price": 9000,
				"perk": "BLISTERING PACE + RAZOR TURN",
				"accent": Color(0.678, 0.349, 0.941, 1.0),
				"max_speed": 485.0, "boost_speed": 640.0, "accel": 1210.0,
				"steer": 4.75, "grip": 5.4, "boost_grip": 6.7, "starts_with_shield": false,
				"stat_speed": 5, "stat_accel": 5, "stat_turn": 5, "stat_grip": 5,
			}
		"hyper":
			return {
				"id": "hyper", "name": "HYPER PROTOTYPE", "price": 12000,
				"perk": "TOP CLASS + STARTS SHIELDED",
				"accent": Color(0.949, 0.788, 0.161, 1.0),
				"max_speed": 492.0, "boost_speed": 655.0, "accel": 1260.0,
				"steer": 4.85, "grip": 5.7, "boost_grip": 7.0, "starts_with_shield": true,
				"stat_speed": 5, "stat_accel": 5, "stat_turn": 5, "stat_grip": 5,
			}
		_:
			return {
				"id": "rally",
				"name": "RALLY COUPE",
				"price": 0,
				"perk": "BALANCED ALL-ROUNDER",
				"accent": Color(0.851, 0.220, 0.161, 1.0),
				"max_speed": 400.0,
				"boost_speed": 540.0,
				"accel": 900.0,
				"steer": 3.8,
				"grip": 4.2,
				"boost_grip": 5.6,
				"starts_with_shield": false,
				"stat_speed": 3,
				"stat_accel": 3,
				"stat_turn": 3,
				"stat_grip": 3,
			}


static func get_sprite(car_id: String) -> ImageTexture:
	var key: String = car_id if is_valid_id(car_id) else DEFAULT_CAR_ID
	return CarSpritesScript.call("get_sprite", key) as ImageTexture
