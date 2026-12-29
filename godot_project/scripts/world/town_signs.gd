class_name TownSigns
extends RefCounted
## Lettering: the spines in the library, and whatever has been pasted, painted or screwed to a wall. Nobody says any of this. What Howard thinks of it is in the vault's Town_Life.

## One to a spine, and round again.
const TITLES: Array[String] = [
	"KNOTS FOR ONE HAND", "THE PATIENT MULE", "COAL: A LOVE STORY", "SOUP IN WARTIME", "MRS. PELL'S GARDEN", "TWELVE HONEST MEN  (ABRIDGED)", "THE DAM AT DAWN", "ACCORDION FOR TWO", "A HISTORY OF GRAVEL",
	"NOBODY'S CANARY", "GREAT FENCES", "THE LONG WAY TO SCRANTON", "BIRDS I HAVE MISTAKEN", "HOW TO LEAVE A PARTY", "THE WIDOW'S LEDGER", "PIEROGI: THE CIVIL WAR", "MURDER ON THE LOCAL", "SNOW, AND OTHER LIARS",
	"THE BISHOP'S LAWNMOWER", "BRIDGES THAT HELD", "CARE OF THE COMMON BOILER", "MY LIFE IN HATS", "THE EEL QUESTION", "UNDERTOW COUNTY", "PRAYERS FOR MACHINERY", "THE SECOND BEST BAKER", "GEESE", "GEESE, VOL. 2",
	"A GIRL'S GUIDE TO GEOLOGY", "LETTERS FROM A LIGHTHOUSE", "THE QUIET FOREMAN", "SALT", "HOLD THE LANTERN HIGHER", "TAXES OF THE ANCIENTS", "THE LAST TROLLEY", "DOGS WHO WAITED", "THREE SISTERS & A STOVE", "THE UNION SONGBOOK",
	"WEATHER BY ELBOW", "THE CASE OF THE WARM CHAIR", "MOTHS", "WHAT THE RIVER KEPT", "ALTOONA NIGHTS", "FIRST AID FOR POETS", "THE COMPLETE ZIPPER", "A FAIR DAY'S WAGE", "THE MAN WHO COUNTED BRICKS", "TIDY", "UNTIDY",
	"THE REVEREND TAKES A SWING", "PUMPKINS OF NOTE", "SHORTHAND FOR THE BEREAVED", "THE ORCHARD THIEF", "ELEVEN MINUTES IN PITTSBURGH", "THE KIND LANDLORD  (FICTION)", "NIGHT SCHOOL", "ROOMS WITHOUT RADIOS", "THE MIDDLE BROTHER",
	"CLOUDS: A FIELD GUIDE", "BUTTONS OF THE NORTHEAST", "THE HONEST UMPIRE", "SLEDDING FOR ADULTS", "THE CHESS OF FARMERS", "GOODNIGHT, SLAG HEAP", "SEVEN GOOD SHOVELS", "THE MAYOR'S NEW HILL", "OWLS AT WORK",
]

const PAPER: Color = Color("cbbf9e")
const OLD: Color = Color("b8a67c")
const PINK: Color = Color("cfa39a")
const BLUE: Color = Color("9fb0bc")

## [where, which way it faces, size, lines, paper, tilt]. Faces are radians about the upright: 0 is south, PI is north.
const ON_COAL_STREET: Array[Array] = [
	[Vector3(-27.4, 1.7, -7.9), 0.0, Vector2(0.44, 0.58), ["LOST GOOSE", "answers to nothing", "He's fine.", "Leave him."], PAPER, 0.04],
	[Vector3(-17.6, 1.75, -7.86), 0.0, Vector2(0.5, 0.64), ["TOWN MEETING", "canceled", "for lack of", "a town"], OLD, -0.03],
	[Vector3(-5.6, 1.7, -7.85), 0.0, Vector2(0.42, 0.56), ["FOR SALE", "one accordion", "will not demonstrate"], PINK, 0.05],
	[Vector3(13.4, 1.75, -7.84), 0.0, Vector2(0.56, 0.72), ["YOUR DEPOSIT", "IS SAFE", "(it's ours)"], BLUE, 0.0],
	[Vector3(26.6, 1.7, -7.85), 0.0, Vector2(0.44, 0.56), ["GUITAR LESSONS", "I need them"], PAPER, -0.05],
	[Vector3(39.5, 1.7, -7.85), 0.0, Vector2(0.46, 0.6), ["BAKE SALE", "raising funds", "for an oven"], OLD, 0.03],
	[Vector3(-25.6, 1.75, 7.9), PI, Vector2(0.48, 0.62), ["SKATE NIGHT", "every Friday", "until further ice"], BLUE, 0.02],
	[Vector3(-12.4, 1.7, 7.9), PI, Vector2(0.42, 0.56), ["THIS IS NOT", "A PLACE TO STAND"], PAPER, -0.04],
	[Vector3(2.5, 1.75, 7.9), PI, Vector2(0.46, 0.6), ["WANTED", "man with truck", "or just truck"], OLD, 0.05],
	[Vector3(39.2, 1.7, 7.9), PI, Vector2(0.44, 0.58), ["DUES ARE DUE", "They are always due", "Local 214"], PINK, 0.0],
	[Vector3(19.55, 1.7, 19.0), PI * 0.5, Vector2(0.44, 0.58), ["BREAKER ST.", "is that way", "and still open", "(we checked)"], PAPER, 0.03],
]
const ON_BREAKER_STREET: Array[Array] = [
	[Vector3(11.0, 1.7, 46.62), 0.0, Vector2(0.44, 0.58), ["PSYCHIC FAIR", "You'll know when"], PINK, 0.03],
	[Vector3(27.5, 1.75, 46.62), 0.0, Vector2(0.5, 0.64), ["QUIET", "please", "(we can hear you", "out here)"], PAPER, 0.0],
	[Vector3(45.6, 1.7, 46.62), 0.0, Vector2(0.46, 0.6), ["READING HOUR", "Saturdays", "It's 50 minutes"], BLUE, -0.03],
	[Vector3(63.4, 1.7, 46.62), 0.0, Vector2(0.44, 0.58), ["HEMS", "while you wait", "and wait"], OLD, 0.04],
	[Vector3(-9.6, 1.7, 46.62), 0.0, Vector2(0.44, 0.58), ["ONE SOCK", "found", "Bring the other", "to prove it"], PAPER, -0.05],
	[Vector3(0.2, 1.7, 60.38), PI, Vector2(0.44, 0.58), ["LIVE BAIT", "mostly"], OLD, 0.02],
	[Vector3(27.4, 1.75, 60.38), PI, Vector2(0.5, 0.64), ["ROOM TO LET", "view of a room", "to let"], PAPER, 0.0],
	[Vector3(40.4, 1.7, 60.38), PI, Vector2(0.46, 0.6), ["BOWLING LEAGUE", "needs pins"], BLUE, 0.04],
	[Vector3(53.7, 1.7, 60.38), PI, Vector2(0.44, 0.58), ["KARATE", "8 easy payments", "of effort"], PINK, -0.03],
]
## Chalk, paint, and somebody's handwriting: [where, way it faces, words, how tall, color].
const SCRAWLS: Array[Array] = [
	[Vector3(19.55, 2.2, 38.5), PI * 0.5, "GERALD WAS HERE", 0.24, Color("b8c4a8")],
	[Vector3(19.55, 1.86, 38.4), PI * 0.5, "and we were glad", 0.12, Color("c8a8a0")],
	[Vector3(26.95, 1.7, 41.0), -PI * 0.5, "THE HILL REMEMBERS", 0.2, Color("a8483c")],
	[Vector3(-4.98, 2.5, -14.8), PI * 0.5, "NICE TRY", 0.22, Color("8fa8b8")],
	[Vector3(26.98, 2.1, 9.4), -PI * 0.5, "TOM + VERA  '87", 0.13, Color("c8bfa0")],
	[Vector3(12.6, 1.5, 60.4), PI, "ED IS STILL OUT", 0.14, Color("c8bfa0")],
]
