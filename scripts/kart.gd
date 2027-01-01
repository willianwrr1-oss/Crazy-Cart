extends RefCounted
class_name Kart
## Estado de um competidor. SAVE lista tudo o que vai para o salvamento da corrida.
const SAVE := ["id", "human", "name", "car", "look", "tyre", "parts", "style", "skill", "pos", "yaw", "vel", "vy", "air", "pid", "idx", "s", "prog", "lap", "place", "done", "done_t", "lap_t", "best",
	"steer", "drift", "drift_t", "slide", "boost_t", "boost_k", "spin_t", "spin_a", "inv_t", "shrink_t", "shield_t", "magnet_t", "draft_t", "coins", "item", "item_n", "roul_t", "roul_i", "use_t", "stuck_t", "wrong_t",
	"off", "over", "hits", "taken", "minis", "top", "offset", "cut_lap", "want_cut", "hold_t", "start_q", "jump_t", "seen"]
var id := 0
var human := false
var name := ""
var car := "faisca"
var look := {}
var tyre := "rua"
var parts := {}
var style := {}
var skill := 1.0
var st := {}            # atributos calculados
var pos := Vector3.ZERO
var yaw := 0.0
var vel := Vector3.ZERO # horizontal
var vy := 0.0
var air := false
var pid := 0
var idx := 0
var s := 0.0
var prog := 0.0
var lap := 0
var place := 1
var done := false
var done_t := 0.0
var lap_t := 0.0
var best := 0.0
var steer := 0.0
var drift := 0
var drift_t := 0.0
var slide := 0.0        # ângulo visual da derrapagem
var boost_t := 0.0
var boost_k := 1.0
var spin_t := 0.0
var spin_a := 0.0
var inv_t := 0.0
var shrink_t := 0.0
var shield_t := 0.0
var magnet_t := 0.0
var draft_t := 0.0
var coins := 0
var item := ""
var item_n := 0
var roul_t := 0.0
var roul_i := ""
var seen := []             # itens já recebidos, do mais novo ao mais antigo
var use_t := 0.0
var stuck_t := 0.0
var wrong_t := 0.0
var off := false
var over := 0
var hits := 0
var taken := 0
var minis := 0
var top := 0.0
var offset := 0.0
var cut_lap := -1
var want_cut := false
var hold_t := 0.0
var start_q := 0.0
# comandos do quadro
var in_steer := 0.0
var in_gas := 0.0
var in_brake := 0.0
var in_drift := false
var jump_t := 0.0          # espera até poder pular de novo
var jump_q := 0.0          # pedido de pulo ainda válido (apertou um pouco antes de tocar o chão)
# só para o desenho
var ppos := Vector3.ZERO
var pyaw := 0.0
var braking := false

func fwd() -> Vector3: return Vector3(-sin(yaw), 0, -cos(yaw))
func side() -> Vector3: return Vector3(cos(yaw), 0, -sin(yaw))
func speed() -> float: return vel.dot(fwd())
func setup() -> void: st = Data.stats(car, parts, tyre)
func save() -> Dictionary:
	var d := {}
	for k in SAVE: d[k] = get(k)
	return d
func load_from(d: Dictionary) -> void:
	for k in SAVE: if d.has(k): set(k, d[k])
	item = Data.item_id(item); roul_i = Data.item_id(roul_i)
	setup(); ppos = pos; pyaw = yaw
func slope_y(t: Track) -> float: return t.path(pid).slope[t.path(pid).wrapi_(idx)]
