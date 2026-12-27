extends Resource

const STARTING_MOWER_STOCK := 20

@export var run_seed: int
@export var character_id := ""
@export var difficulty := 1
@export var health := 100
@export var max_health := 100
@export var sparse_routes := false
@export var level_index := 0
@export var collection: Array[int] = []
@export var loadout: Array[int] = []
@export var graft_inventory: Array[int] = []
@export var graft_assignments: Dictionary[int, int] = {}
@export var graft_slot_assignments: Dictionary[int, Array] = {}
## Legacy saves can contain an outstanding four-node offer. Load discards it.
@export var pending_graft_offer: Array[int] = []
@export var potions: Array[String] = []
@export var battles_without_potion := 0
@export var plant_levels: Dictionary[int, int] = {}
@export var first_mower_drop_claimed := false
@export var fleeting_spent_remainder := 0
@export var fleeting_copies_used := 0
@export var graft_health_remainder := 0
@export var cattail_battles := 0
@export var cashback_remainder := 0
@export var extra_slots := 0
@export var silver := 0
@export var silver_bonus_remainder := 0
# Legacy fields used to migrate pre-character saves to health.
@export var mower_stock := STARTING_MOWER_STOCK
@export var mower_capacity := STARTING_MOWER_STOCK
@export var route_event: Dictionary = {}
@export var events_seen: Array[String] = []
@export var event_relics: Dictionary = {}
@export var event_contracts: Dictionary = {}
@export var event_deposit: Dictionary = {}
@export var event_seed_order := ""
@export var hibernating_plants: Dictionary[int, Dictionary] = {}
@export var silver_spent := 0
@export var discounted_plant := -1
@export var ice_shroom_activations := 0
@export var first_mower_sun_claimed := false
@export var next_level_sun := 0
@export var camp_sun_bonus := 0
@export var relics: Dictionary = {}
@export var curses: Array[String] = []
@export var support_discount_plant := 0
@export var support_sun_plants: Dictionary[int, int] = {}
@export var stats := {"spent":0,"seconds":0,"kills":0}
@export var played_msec := 0
# Legacy checkpoint field.
@export var mower_lane := 0
@export var finished := false
@export var route_version := 0
@export var route_chest: Dictionary = {}
@export var route_bounty_choice := ""
@export var route_path: Dictionary = {}
@export var route_kinds: Dictionary = {}
@export var route_ink: Dictionary = {}
@export var route_ink_layout_version := 0
@export var route_lane := -1
@export var route_service_started := false
@export var route_camp_upgraded := false
@export var camp_visit_upgrades := 0
@export var route_shop_stock: Array = []
@export var next_shop_free := false
@export var route_shop_free := false
@export var shop_refreshes := 0
@export var mounted_mowers: Array[bool] = []
