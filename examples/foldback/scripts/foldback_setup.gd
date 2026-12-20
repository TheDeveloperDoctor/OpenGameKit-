class_name FoldbackSetup
extends RefCounted
## One-time registration of FOLDBACK content with the OGK services: sounds,
## achievements, game settings and the UI theme. Idempotent, so any scene can
## be launched directly from the editor (F6) without a boot scene.

const SCORES_KEY := "foldback_scores"
const TUTORIAL_KEY := "foldback_tutorial_done"
const SETTING_PATH_PREVIEW := &"path_preview"

## Procedural sound definitions (see [OGKSfxSynth]).
const SOUNDS := {
	&"fold": {"wave": "noise", "freq": 900.0, "duration": 0.09, "volume": 0.35, "seed": 3},
	&"shift": {"wave": "triangle", "freq": 520.0, "freq_end": 700.0, "duration": 0.07, "volume": 0.4},
	&"gem": {"wave": "square", "freq": 988.0, "freq_end": 1480.0, "duration": 0.09, "volume": 0.3},
	&"shield": {"wave": "sine", "freq": 440.0, "freq_end": 880.0, "duration": 0.25, "volume": 0.5},
	&"shield_break": {"wave": "noise", "freq": 300.0, "duration": 0.3, "volume": 0.5, "seed": 11},
	&"clutch": {"wave": "square", "freq": 660.0, "freq_end": 1320.0, "duration": 0.18, "volume": 0.3},
	&"death": {"wave": "noise", "freq": 120.0, "duration": 0.6, "volume": 0.7, "seed": 5},
	&"ui": {"wave": "sine", "freq": 760.0, "duration": 0.05, "volume": 0.4},
	&"best": {"wave": "triangle", "freq": 523.0, "freq_end": 1046.0, "duration": 0.45, "volume": 0.5},
}

## id -> [title key, description key, target]
const ACHIEVEMENTS := {
	&"first_fold": ["ACH_FIRST_FOLD", "ACH_FIRST_FOLD_DESC", 1],
	&"survivor_30": ["ACH_SURVIVOR_30", "ACH_SURVIVOR_30_DESC", 30],
	&"survivor_60": ["ACH_SURVIVOR_60", "ACH_SURVIVOR_60_DESC", 60],
	&"clutch_10": ["ACH_CLUTCH_10", "ACH_CLUTCH_10_DESC", 10],
	&"gems_100": ["ACH_GEMS_100", "ACH_GEMS_100_DESC", 100],
	&"combo_20": ["ACH_COMBO_20", "ACH_COMBO_20_DESC", 20],
}

static var _done: bool = false
static var _theme: Theme


static func ensure() -> void:
	if _done:
		return
	_done = true
	for sound_name: StringName in SOUNDS:
		OGK.audio.register(sound_name, OGKSfxSynth.generate(SOUNDS[sound_name]))
	for id: StringName in ACHIEVEMENTS:
		var def: Array = ACHIEVEMENTS[id]
		OGK.achievements.define(id, def[0], def[1], def[2])
	OGK.settings.register(SETTING_PATH_PREVIEW, true, {"label": "SETTINGS_PATH_PREVIEW"})


static func theme() -> Theme:
	if _theme == null:
		_theme = OGKThemeFactory.build()
	return _theme


static func high_scores() -> OGKHighScoreTable:
	return OGKHighScoreTable.new(OGK.save, SCORES_KEY, 10)
