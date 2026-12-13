class_name GimbozData
extends RefCounted

const MEMBERS: Array[Dictionary] = [
    {
        "name": "KOKO", "title": "THE FOUNDER", "id": 0,
        "body": Color(0.31, 0.74, 0.32), "belly": Color(0.84, 0.91, 0.59),
        "accent": Color(0.93, 0.74, 0.24), "outfit": "crown",
        "tagline": "Built the church. Knows every tunnel."
    },
    {
        "name": "MERC", "title": "THE FIXER", "id": 7,
        "body": Color(0.22, 0.62, 0.36), "belly": Color(0.76, 0.89, 0.55),
        "accent": Color(0.78, 0.18, 0.16), "outfit": "suit",
        "tagline": "Always has a chip in the right pocket."
    },
    {
        "name": "MOONMARK", "title": "NIGHTWATCH", "id": 23,
        "body": Color(0.18, 0.48, 0.39), "belly": Color(0.70, 0.86, 0.72),
        "accent": Color(0.45, 0.88, 0.78), "outfit": "beanie",
        "tagline": "Sees in the dark. Rarely blinks."
    },
    {
        "name": "BAYC", "title": "THE HEIR", "id": 111,
        "body": Color(0.39, 0.70, 0.24), "belly": Color(0.92, 0.89, 0.53),
        "accent": Color(0.94, 0.63, 0.14), "outfit": "tophat",
        "tagline": "Old money. Older frog money."
    },
    {
        "name": "6IX", "title": "SIXTH SEAT", "id": 444,
        "body": Color(0.47, 0.77, 0.39), "belly": Color(0.87, 0.94, 0.66),
        "accent": Color(0.64, 0.27, 0.78), "outfit": "chain",
        "tagline": "Never sits in the same room twice."
    },
    {
        "name": "FREDDIE", "title": "CHAPEL DJ", "id": 666,
        "body": Color(0.25, 0.68, 0.46), "belly": Color(0.74, 0.92, 0.59),
        "accent": Color(0.93, 0.39, 0.19), "outfit": "headphones",
        "tagline": "Keeps the underground on beat."
    },
    {
        "name": "FROSTYZ", "title": "THE GOLEM", "id": 1337,
        "body": Color(0.42, 0.69, 0.62), "belly": Color(0.78, 0.91, 0.84),
        "accent": Color(0.65, 0.94, 1.0), "outfit": "visor",
        "tagline": "Half frog. Half relic. All trouble."
    },
    {
        "name": "TRUTH", "title": "THE SEER", "id": 2222,
        "body": Color(0.35, 0.64, 0.27), "belly": Color(0.91, 0.90, 0.57),
        "accent": Color(0.92, 0.83, 0.28), "outfit": "hood",
        "tagline": "Knows what the runestones remember."
    },
    {
        "name": "CODENAME", "title": "THE WARDEN", "id": 4443,
        "body": Color(0.17, 0.56, 0.32), "belly": Color(0.71, 0.88, 0.58),
        "accent": Color(0.35, 0.95, 0.49), "outfit": "warden",
        "tagline": "The last friendly face before daylight."
    }
]

const OUTFITS: Array[String] = ["crown", "suit", "beanie", "tophat", "chain", "headphones", "visor", "hood", "warden", "bandana", "medal", "none"]
const BODY_COLORS: Array[Color] = [
    Color(0.26, 0.67, 0.33), Color(0.18, 0.55, 0.38), Color(0.42, 0.74, 0.27),
    Color(0.30, 0.72, 0.52), Color(0.52, 0.70, 0.24), Color(0.20, 0.60, 0.27),
    Color(0.36, 0.78, 0.42), Color(0.14, 0.48, 0.34)
]
const BELLY_COLORS: Array[Color] = [
    Color(0.84, 0.92, 0.59), Color(0.74, 0.90, 0.69), Color(0.93, 0.88, 0.53),
    Color(0.82, 0.95, 0.74), Color(0.90, 0.93, 0.62), Color(0.72, 0.86, 0.55)
]
const ACCENT_COLORS: Array[Color] = [
    Color(0.94, 0.73, 0.20), Color(0.90, 0.24, 0.18), Color(0.38, 0.90, 0.80),
    Color(0.69, 0.34, 0.82), Color(0.96, 0.42, 0.18), Color(0.85, 0.88, 0.92),
    Color(0.40, 0.95, 0.48), Color(0.90, 0.84, 0.28)
]

static func get_member(index: int) -> Dictionary:
    return MEMBERS[clampi(index, 0, MEMBERS.size() - 1)].duplicate(true)

static func config_for_id(raw_id: int) -> Dictionary:
    var id := clampi(raw_id, 1, 4444)
    for member in MEMBERS:
        if int(member["id"]) == id:
            var found := member.duplicate(true)
            found["custom"] = false
            found["id"] = id
            return found

    var rng := RandomNumberGenerator.new()
    rng.seed = 7717 + id * 92821
    var idx := rng.randi_range(0, BODY_COLORS.size() - 1)
    var body: Color = BODY_COLORS[idx]
    var cfg := {
        "name": "GIMBOZ #%d" % id,
        "title": "UNDERGROUND INITIATE",
        "id": id,
        "body": body.lerp(Color(rng.randf_range(0.17, 0.42), rng.randf_range(0.52, 0.78), rng.randf_range(0.26, 0.48)), 0.35),
        "belly": BELLY_COLORS[rng.randi_range(0, BELLY_COLORS.size() - 1)],
        "accent": ACCENT_COLORS[rng.randi_range(0, ACCENT_COLORS.size() - 1)],
        "outfit": OUTFITS[rng.randi_range(0, OUTFITS.size() - 1)],
        "tagline": "A newly surfaced member of the Underground.",
        "custom": true
    }
    return cfg

static func preset_configs() -> Array[Dictionary]:
    var list: Array[Dictionary] = []
    for i in MEMBERS.size():
        var member := MEMBERS[i].duplicate(true)
        member["custom"] = false
        list.append(member)
    return list

static func initials_for(name: String) -> String:
    var words := name.replace("#", "").split(" ", false)
    if words.is_empty():
        return "G"
    if words.size() == 1:
        return words[0].substr(0, 2).to_upper()
    return (words[0].substr(0, 1) + words[1].substr(0, 1)).to_upper()
