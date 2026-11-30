extends Node

const SAVE_PATH: String = "user://rise_progress.cfg"
const LEVEL_COUNT: int = 3

var unlocked_levels: Dictionary = {1: true, 2: false, 3: false}
# Saldo per level (untuk kompatibilitas SkinManager yang sudah ada).
var level_diamonds: Dictionary = {1: 0, 2: 0, 3: 0}
# Rekor terbaik tidak berkurang ketika diamond dibelanjakan.
var best_level_diamonds: Dictionary = {1: 0, 2: 0, 3: 0}
var level_stars: Dictionary = {1: 0, 2: 0, 3: 0}
var unlocked_skins: Array[String] = ["default"]
var current_skin_id: String = "default"

func _ready() -> void:
	load_game()

func complete_level(level_number: int, diamonds: int, stars: int) -> void:
	if not unlocked_levels.has(level_number):
		push_warning("Nomor level tidak valid: %d" % level_number)
		return

	# Hanya selisih rekor baru yang masuk saldo, agar tidak bisa
	# mengembalikan diamond yang sudah dibelanjakan dengan replay.
	var old_best: int = get_level_diamonds(level_number)
	var new_best: int = maxi(old_best, maxi(diamonds, 0))
	level_diamonds[level_number] = int(level_diamonds.get(level_number, 0)) + new_best - old_best
	best_level_diamonds[level_number] = new_best
	level_stars[level_number] = maxi(get_level_stars(level_number), clampi(stars, 0, 3))
	unlocked_levels[level_number] = true

	var next_level: int = level_number + 1
	if unlocked_levels.has(next_level):
		unlocked_levels[next_level] = true

	if save_game():
		print("Progress tersimpan: level ", level_number, ", diamond terbaik ", new_best, ", bintang ", level_stars[level_number], ", saldo ", get_total_diamonds())

func is_level_unlocked(level_number: int) -> bool:
	return bool(unlocked_levels.get(level_number, false))

func get_level_diamonds(level_number: int) -> int:
	return int(best_level_diamonds.get(level_number, 0))

func get_level_stars(level_number: int) -> int:
	return int(level_stars.get(level_number, 0))

func get_total_diamonds() -> int:
	var total: int = 0
	for amount in level_diamonds.values():
		total += int(amount)
	return total

# SkinManager memanggil save_game() setelah pengurangan saldo dan
# penambahan skin berhasil. Jangan simpan transaksi separuh jalan di sini.
func spend_diamonds(amount: int) -> bool:
	if amount < 0 or get_total_diamonds() < amount:
		return false
	var remaining: int = amount
	for level_number in range(1, LEVEL_COUNT + 1):
		var available: int = int(level_diamonds.get(level_number, 0))
		var deduction: int = mini(available, remaining)
		level_diamonds[level_number] = available - deduction
		remaining -= deduction
		if remaining == 0:
			break
	return true

func save_game() -> bool:
	var config := ConfigFile.new()
	config.set_value("progress", "unlocked_levels", unlocked_levels)
	config.set_value("progress", "level_diamonds", level_diamonds)
	config.set_value("progress", "best_level_diamonds", best_level_diamonds)
	config.set_value("progress", "level_stars", level_stars)
	config.set_value("skins", "unlocked_skins", unlocked_skins)
	config.set_value("skins", "current_skin_id", current_skin_id)
	var error: Error = config.save(SAVE_PATH)
	if error != OK:
		push_error("GameProgress: gagal menyimpan data, kode error %d" % error)
		return false
	return true

func load_game() -> void:
	var config := ConfigFile.new()
	var error: Error = config.load(SAVE_PATH)
	if error == ERR_FILE_NOT_FOUND:
		return
	if error != OK:
		push_error("GameProgress: gagal membaca save, kode error %d" % error)
		return

	var saved_unlocks: Dictionary = config.get_value("progress", "unlocked_levels", {})
	var saved_balance: Dictionary = config.get_value("progress", "level_diamonds", {})
	var saved_best: Dictionary = config.get_value("progress", "best_level_diamonds", saved_balance)
	var saved_stars: Dictionary = config.get_value("progress", "level_stars", {})
	for level_number in range(1, LEVEL_COUNT + 1):
		unlocked_levels[level_number] = bool(saved_unlocks.get(level_number, level_number == 1))
		level_diamonds[level_number] = maxi(0, int(saved_balance.get(level_number, 0)))
		best_level_diamonds[level_number] = maxi(0, int(saved_best.get(level_number, 0)))
		level_stars[level_number] = clampi(int(saved_stars.get(level_number, 0)), 0, 3)
	unlocked_levels[1] = true

	var saved_skins: Array = config.get_value("skins", "unlocked_skins", ["default"])
	unlocked_skins = ["default"]
	for skin in saved_skins:
		var skin_id: String = str(skin)
		if not unlocked_skins.has(skin_id):
			unlocked_skins.append(skin_id)
	current_skin_id = str(config.get_value("skins", "current_skin_id", "default"))
	if not unlocked_skins.has(current_skin_id):
		current_skin_id = "default"
	print("GameProgress loaded. Saldo diamond: ", get_total_diamonds())
