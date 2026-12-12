class_name MusicIndex
## Erzeugt von tools/sounds.py: die Musikstücke zum Umschalten, das erste ist voreingestellt.
## Pfad mit res:// liegt im Spielpaket, sonst neben dem Spiel (nachladen). Länge und Beginn der
## Schleife in Sekunden (davor ein Intro, das nur beim ersten Mal läuft). long und long_length: die lange
## Fassung mit Intro und Schluss (tools/lang_spiel.py), auch sie neben dem Spiel.

const TRACKS := {
	"chiptune": {"name": "Chiptune", "path": "res://assets/sounds/music.ogg", "length": 29.090909, "loop_from": 0.000000, "long": "musik/lang_chiptune.ogg", "long_length": 194.727279},
	"trance": {"name": "Techno-Trance", "path": "musik/music_trance.ogg", "length": 69.565217, "loop_from": 13.913043, "long": "musik/lang_trance.ogg", "long_length": 203.260862},
	"lounge": {"name": "Lounge", "path": "musik/music_lounge.ogg", "length": 74.482759, "loop_from": 8.275862, "long": "musik/lang_lounge.ogg", "long_length": 198.482766},
	"metal": {"name": "Metal", "path": "musik/music_metal.ogg", "length": 54.000000, "loop_from": 6.000000, "long": "musik/lang_metal.ogg", "long_length": 190.000000},
	"bigbeat": {"name": "Big Beat", "path": "musik/music_bigbeat.ogg", "length": 68.571429, "loop_from": 13.714286, "long": "musik/lang_bigbeat.ogg", "long_length": 199.428571},
	"dnb": {"name": "Drum & Bass", "path": "musik/music_dnb.ogg", "length": 66.206897, "loop_from": 11.034483, "long": "musik/lang_dnb.ogg", "long_length": 205.379320},
	"punk": {"name": "Punk Rock", "path": "musik/music_punk.ogg", "length": 45.473684, "loop_from": 5.052632, "long": "musik/lang_punk.ogg", "long_length": 189.947370},
	"hiphop": {"name": "Hip Hop", "path": "musik/music_hiphop.ogg", "length": 96.000000, "loop_from": 10.666667, "long": "musik/lang_hiphop.ogg", "long_length": 187.000000},
	"blasmusik": {"name": "Blasmusik", "path": "musik/music_blasmusik.ogg", "length": 65.454545, "loop_from": 7.272727, "long": "musik/lang_blasmusik.ogg", "long_length": 188.454535},
	"polka": {"name": "Polka", "path": "musik/music_polka.ogg", "length": 56.842105, "loop_from": 6.315789, "long": "musik/lang_polka.ogg", "long_length": 188.815782},
	"hardbop": {"name": "Hard Bop", "path": "musik/music_hardbop.ogg", "length": 90.909091, "loop_from": 3.636364, "long": "musik/lang_hardbop.ogg", "long_length": 198.045465},
	"hardstyle": {"name": "Hardstyle", "path": "musik/music_hardstyle.ogg", "length": 76.800000, "loop_from": 12.800000, "long": "musik/lang_hardstyle.ogg", "long_length": 200.200000},
	"singularitaet": {"name": "Singularität", "path": "musik/music_singularitaet.ogg", "length": 80.000000, "loop_from": 11.428571},
}
