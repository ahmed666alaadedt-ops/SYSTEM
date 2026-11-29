extends RefCounted
class_name SystemCharacterWardrobe

# SYSTEM WORLD - shared wardrobe catalogue for all four worlds.
# The wardrobe is globally accessible; NPC defaults remain world-appropriate.
# Outfit descriptions are catalogue data, not a claim that final garment meshes exist.

const WORLD_IDS := ["modern", "history", "fantasy", "greed"]

const MIYAR_OUTFITS := {
	"modern": {"title":"أناقة المستقبل","design":"زي أسود أنيق بتفاصيل ذهبية وزرقاء مع عباءة شفافة خفيفة","style":"signature","main_color":Color(0.035,0.10,0.19),"secondary_color":Color(0.12,0.72,0.95),"detail_color":Color(0.82,0.91,1.0),"accessories":"إكسسوارات تقنية ناعمة"},
	"history": {"title":"الإمبراطورة","design":"زي إمبراطوري تاريخي فاخر بتطريز ذهبي وأقمشة ملكية","style":"royal","main_color":Color(0.48,0.035,0.09),"secondary_color":Color(0.82,0.57,0.19),"detail_color":Color(1.0,0.83,0.48),"accessories":"حلي وتاج تاريخي"},
	"fantasy": {"title":"الساحرة الملكية","design":"زي فانتازي ملكي أسود وذهبي مع أحجار زرقاء وعباءة سحرية","style":"magic","main_color":Color(0.19,0.055,0.36),"secondary_color":Color(0.42,0.20,0.78),"detail_color":Color(0.55,0.88,1.0),"accessories":"رموز سحرية مضيئة"},
	"greed": {"title":"صيادة جزيرة الطمع","design":"زي مغامرة فاخر أسود وذهبي مناسب للاستكشاف والقتال","style":"adventure","main_color":Color(0.018,0.018,0.035),"secondary_color":Color(0.20,0.17,0.29),"detail_color":Color(0.70,0.65,0.88),"accessories":"حزام أدوات ومعدات استكشاف"}
}

const ADAM_OUTFITS := {
	"modern": {"title":"أناقة المستقبل الرجالية","design":"معطف أسود مرتفع الياقة بتفاصيل ذهبية وإضاءات زرقاء","style":"signature","main_color":Color(0.035,0.09,0.15),"secondary_color":Color(0.08,0.55,0.78),"detail_color":Color(0.75,0.88,0.98),"accessories":"إكسسوارات تقنية راقية"},
	"history": {"title":"الأمير والمحارب","design":"زي تاريخي ملكي مع درع خفيف وعباءة وتطريز ذهبي","style":"royal","main_color":Color(0.28,0.10,0.045),"secondary_color":Color(0.65,0.38,0.12),"detail_color":Color(0.90,0.73,0.38),"accessories":"حزام وزخارف تاريخية"},
	"fantasy": {"title":"الفارس الأسطوري","design":"زي فارس ملكي داكن مع درع سحري ورموز زرقاء","style":"magic","main_color":Color(0.12,0.08,0.25),"secondary_color":Color(0.30,0.22,0.58),"detail_color":Color(0.55,0.82,1.0),"accessories":"عباءة ورموز سحرية"},
	"greed": {"title":"حارس جزيرة الطمع","design":"زي مغامر قتالي أسود مع معدات خفيفة وتفاصيل فضية","style":"adventure","main_color":Color(0.025,0.025,0.04),"secondary_color":Color(0.22,0.18,0.27),"detail_color":Color(0.78,0.68,0.48),"accessories":"معدات استكشاف"}
}

# One shared wardrobe inventory. Players can open it in any world.
# Availability tags describe where each outfit is thematically suitable.
const OUTFIT_CATALOG := [
	{"id":"modern_casual","title":"مدني عصري","category":"modern","worlds":["modern","greed"],"gender":"unisex","description":"ملابس يومية عصرية متعددة القطع"},
	{"id":"school_uniform","title":"زي مدرسي","category":"school","worlds":["modern"],"gender":"unisex","description":"قميص وسترة وربطة أو تنورة/بنطال مدرسي"},
	{"id":"formal_suit","title":"بدلة رسمية","category":"modern","worlds":["modern"],"gender":"unisex","description":"ملابس رسمية أنيقة"},
	{"id":"streetwear","title":"أزياء الشارع","category":"modern","worlds":["modern","greed"],"gender":"unisex","description":"سترات وأحذية وملابس شارع حديثة"},
	{"id":"modern_tactical","title":"زي تكتيكي حديث","category":"combat","worlds":["modern","greed"],"gender":"unisex","description":"ملابس عمليات حديثة وحمالات معدات"},
	{"id":"modern_armor","title":"درع حديث","category":"armor","worlds":["modern","greed"],"gender":"unisex","description":"درع واقٍ حديث وقطع حماية"},
	{"id":"hunter_gear","title":"زي الصياد","category":"adventure","worlds":["modern","greed"],"gender":"unisex","description":"ملابس صيادين عملية مع معدات ميدانية"},
	{"id":"historical_civilian","title":"زي تاريخي مدني","category":"historical","worlds":["history"],"gender":"unisex","description":"أزياء مدنية مستوحاة من الحقبة التاريخية المختارة"},
	{"id":"historical_royal","title":"زي ملكي تاريخي","category":"historical","worlds":["history"],"gender":"unisex","description":"أقمشة ملكية وتطريز وحلي"},
	{"id":"historical_light_armor","title":"درع تاريخي خفيف","category":"armor","worlds":["history"],"gender":"unisex","description":"درع خفيف مناسب للحركة"},
	{"id":"historical_full_armor","title":"درع تاريخي كامل","category":"armor","worlds":["history"],"gender":"unisex","description":"درع معدني كامل مع خوذة وواقيات"},
	{"id":"fantasy_mage","title":"زي ساحر","category":"fantasy","worlds":["fantasy"],"gender":"unisex","description":"رداء سحري وقطع طاقة"},
	{"id":"fantasy_royal","title":"زي ملكي أسطوري","category":"fantasy","worlds":["fantasy"],"gender":"unisex","description":"ملابس ملكية خيالية فاخرة"},
	{"id":"fantasy_armor","title":"درع أسطوري","category":"armor","worlds":["fantasy"],"gender":"unisex","description":"درع خيالي مزخرف ورموز طاقة"},
	{"id":"fantasy_ranger","title":"زي مستكشف أسطوري","category":"adventure","worlds":["fantasy"],"gender":"unisex","description":"ملابس استكشاف خفيفة وعباءة"},
	{"id":"greed_explorer","title":"زي مستكشف الجزيرة","category":"adventure","worlds":["greed"],"gender":"unisex","description":"ملابس مغامرة وحقائب وأدوات"},
	{"id":"greed_combat","title":"زي قتال الجزيرة","category":"combat","worlds":["greed"],"gender":"unisex","description":"زي قتال مرن مع واقيات"},
	{"id":"greed_elite","title":"زي النخبة","category":"adventure","worlds":["greed","modern"],"gender":"unisex","description":"زي فاخر للمهمات الخاصة"}
]

static func get_miyar_outfit(world_id: String) -> Dictionary:
	return MIYAR_OUTFITS.get(world_id, MIYAR_OUTFITS["modern"]).duplicate(true)

static func get_adam_outfit(world_id: String) -> Dictionary:
	return ADAM_OUTFITS.get(world_id, ADAM_OUTFITS["modern"]).duplicate(true)

static func get_world_outfits(world_id: String) -> Dictionary:
	return {"world_id":world_id,"miyar":get_miyar_outfit(world_id),"adam":get_adam_outfit(world_id)}

static func is_supported_world(world_id: String) -> bool:
	return WORLD_IDS.has(world_id)

static func get_all_world_ids() -> Array:
	return WORLD_IDS.duplicate()

static func get_outfit_catalog() -> Array:
	return OUTFIT_CATALOG.duplicate(true)

static func get_outfits_for_world(world_id: String) -> Array:
	var result: Array = []
	for outfit in OUTFIT_CATALOG:
		if outfit.get("worlds", []).has(world_id):
			result.append(outfit.duplicate(true))
	return result

static func get_outfit_by_id(outfit_id: String) -> Dictionary:
	for outfit in OUTFIT_CATALOG:
		if str(outfit.get("id", "")) == outfit_id:
			return outfit.duplicate(true)
	return {}

static func is_outfit_available_in_world(outfit_id: String, world_id: String) -> bool:
	var outfit := get_outfit_by_id(outfit_id)
	return not outfit.is_empty() and outfit.get("worlds", []).has(world_id)
