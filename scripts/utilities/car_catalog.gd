class_name CarCatalog
extends RefCounted

const CarSpritesScript: GDScript = preload("res://scripts/utilities/car_sprites.gd")
const DEFAULT_CAR_ID: String = "rally"
const CAR_ORDER: Array = ["rally", "buggy", "muscle", "armored", "formula"]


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
				"price": 75,
				"perk": "RAZOR TURNS + HIGH GRIP",
				"accent": Color(0.243, 0.537, 0.282, 1.0),
				"max_speed": 390.0,
				"boost_speed": 530.0,
				"accel": 1040.0,
				"steer": 4.65,
				"grip": 5.2,
				"boost_grip": 6.4,
				"starts_with_shield": false,
				"stat_speed": 3,
				"stat_turn": 5,
				"stat_grip": 5,
			}
		"muscle":
			return {
				"id": "muscle",
				"name": "MUSCLE V8",
				"price": 150,
				"perk": "HIGH SPEED + WIDE DRIFT",
				"accent": Color(0.949, 0.788, 0.161, 1.0),
				"max_speed": 445.0,
				"boost_speed": 585.0,
				"accel": 980.0,
				"steer": 3.7,
				"grip": 3.25,
				"boost_grip": 4.5,
				"starts_with_shield": false,
				"stat_speed": 4,
				"stat_turn": 3,
				"stat_grip": 2,
			}
		"armored":
			return {
				"id": "armored",
				"name": "ARMORED RIG",
				"price": 250,
				"perk": "STARTS EVERY RUN SHIELDED",
				"accent": Color(0.184, 0.431, 0.651, 1.0),
				"max_speed": 385.0,
				"boost_speed": 520.0,
				"accel": 840.0,
				"steer": 3.5,
				"grip": 4.8,
				"boost_grip": 6.0,
				"starts_with_shield": true,
				"stat_speed": 2,
				"stat_turn": 2,
				"stat_grip": 4,
			}
		"formula":
			return {
				"id": "formula",
				"name": "F1 INTERCEPTOR",
				"price": 400,
				"perk": "TOP SPEED + QUICK ACCEL",
				"accent": Color(0.910, 0.416, 0.090, 1.0),
				"max_speed": 470.0,
				"boost_speed": 610.0,
				"accel": 1140.0,
				"steer": 4.3,
				"grip": 5.0,
				"boost_grip": 6.4,
				"starts_with_shield": false,
				"stat_speed": 5,
				"stat_turn": 4,
				"stat_grip": 5,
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
				"stat_turn": 3,
				"stat_grip": 3,
			}


static func get_sprite(car_id: String) -> ImageTexture:
	var key: String = car_id if is_valid_id(car_id) else DEFAULT_CAR_ID
	return CarSpritesScript.call("get_sprite", key) as ImageTexture
