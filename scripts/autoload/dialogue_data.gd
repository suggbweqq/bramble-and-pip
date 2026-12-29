extends Node
## Original story scripts, Dugger mentoring tips, Clara secrets, Quiz questions, and ending dialogue.

const INTRO_LINES := [
	{"speaker": "Mirror of Whispers", "color": Color(0.76, 0.50, 1.0), "text": "Lady Vexa, hear my chime — Mimi in Clover Valley outshines every witch of this age!"},
	{"speaker": "Lady Vexa", "color": Color(0.84, 0.34, 0.96), "text": "A cheerful spark brighter than mine?! Grub, warm up the mirror! I'll claim her joy before dusk!"},
	{"speaker": "Pip", "color": Color(1.0, 0.82, 0.25), "text": "Hey! Fuzzy-tail! Wake UP! A purple witch just swooped down and grabbed Mimi from the hammock!"},
	{"speaker": "Bramble", "color": Color(0.95, 0.50, 0.28), "text": "Huh? My afternoon nap—wait, MIMI?! Hop in my satchel, Pip. We're climbing Whispering Spire!"}
]

const ENDING_LINES := [
	{"speaker": "Great Glimp Beacon", "color": Color(1.0, 0.92, 0.38), "text": "With every rescued Glimp singing as one, the golden beam blasts Lady Vexa straight off the Spire!"},
	{"speaker": "Lady Vexa", "color": Color(0.84, 0.34, 0.96), "text": "Aaaah—drat this bear and feathered pest! Wait till you see my next rhyme-filled fest!"},
	{"speaker": "Mimi", "color": Color(1.0, 0.62, 0.78), "text": "Bramble! Pip! You climbed all the way up the Spire for me! Let's throw the biggest berry picnic ever!"},
	{"speaker": "Pip", "color": Color(1.0, 0.82, 0.25), "text": "And next time someone wakes me up for a witch chase, I'm charging double acorns!"},
	{"speaker": "Grub (Far Below)", "color": Color(0.55, 0.90, 0.50), "text": "Hold on, Lady Vexa... this boulder is heavier than my lunchbox. I'll dig you out in the sequel!"}
]

const NPC_DIALOGUES := {
	"dugger_meadow": [
		{"speaker": "Dugger", "color": Color(0.82, 0.72, 0.55), "text": "Morning, Bramble! To climb the Spire, learn the moves: JUMP twice to flutter, and hold JUMP to glide with Pip!"},
		{"speaker": "Dugger", "color": Color(0.82, 0.72, 0.55), "text": "Hold STRUT to dash right up steep slopes! Tap SLAM in mid-air for a shockwave, or on the ground to Roll!"},
		{"speaker": "Dugger", "color": Color(0.82, 0.72, 0.55), "text": "Grab Star Shards, Sun Chimes, and rescue trapped Glimps. Head north through the stone arch into Whispering Spire!"}
	],
	"dugger_hub": [
		{"speaker": "Dugger", "color": Color(0.82, 0.72, 0.55), "text": "Welcome to Whispering Spire! Step onto glowing World Portals once you have enough Star Shards and Sun Chimes."},
		{"speaker": "Dugger", "color": Color(0.82, 0.72, 0.55), "text": "Start with Sunlit Cove (1 Star Shard), then Marsh (4), Frostbell Peak (8), and Skyroot Canopy (12)."},
		{"speaker": "Dugger", "color": Color(0.82, 0.72, 0.55), "text": "Once you hold 16 Star Shards and 100 Sun Chimes, Vexa's Quiz Tower opens at the top of the grand stairs!"}
	],
	"clara_cove": [
		{"speaker": "Clara (Vexa's Twin)", "color": Color(0.52, 0.92, 0.72), "text": "Psst! I'm Clara, Lady Vexa's kind sister. Want an embarrassing secret for her Quiz Tower?"},
		{"speaker": "Clara (Vexa's Twin)", "color": Color(0.52, 0.92, 0.72), "text": "Secret #1: Vexa secretly sleeps with a giant plush TURNIP named Sir Wobbles!"}
	],
	"clara_marsh": [
		{"speaker": "Clara (Vexa's Twin)", "color": Color(0.52, 0.92, 0.72), "text": "Don't tell my sister I'm here! Secret #2: Vexa's favorite forbidden midnight snack is pickle-jam pancakes!"}
	],
	"clara_snow": [
		{"speaker": "Clara (Vexa's Twin)", "color": Color(0.52, 0.92, 0.72), "text": "Brrr! Here's Secret #3: Vexa is terrified of tiny fluffy RUBBER DUCKS ever since she was ten!"}
	],
	"thornwick_marsh": [
		{"speaker": "Thornwick", "color": Color(0.68, 0.48, 0.98), "text": "Ooh-hoo! I'm Thornwick! Give me 2 Mystic Coins and I'll shift Bramble into a nimble Moss Beetle!"},
		{"speaker": "Thornwick", "color": Color(0.68, 0.48, 0.98), "text": "Moss Beetle scurries across sticky marsh water and hops higher to reach hidden ledges!"}
	],
	"thornwick_canopy": [
		{"speaker": "Thornwick", "color": Color(0.68, 0.48, 0.98), "text": "Skyroot's winds are wild! For 2 Mystic Coins, I'll shift Bramble into a bouncy Cloud Puff!"}
	],
	"dugger_cove": [
		{"speaker": "Dugger", "color": Color(0.82, 0.72, 0.55), "text": "Swim out across Sunlit Cove! Dive underwater by pressing SLAM while swimming, and keep an eye on your Air bar."},
		{"speaker": "Dugger", "color": Color(0.82, 0.72, 0.55), "text": "Step onto the glowing Sky Pad near the Lighthouse dock to launch into full 3D Flight!"}
	],
	"dugger_rooftop": [
		{"speaker": "Pip", "color": Color(1.0, 0.82, 0.25), "text": "There she is! Dodge her violet bolts, blast her with Seed Shots, and light up the Great Glimp Beacon when it wakes!"}
	]
}

const QUIZ_QUESTIONS := [
	{
		"prompt": "Tile 1 — Adventure Lore:\nWhat is the name of the golden musical bells scattered across every world?",
		"options": ["Sun Chimes", "Moon Whistles", "Honey Bells", "Copper Gongs"],
		"answer": 0
	},
	{
		"prompt": "Tile 2 — Clara's Secret:\nWhat plush vegetable does Lady Vexa secretly hug in her sleep?",
		"options": ["Sir Carrot", "Sir Wobbles (Turnip)", "Count Potato", "Lord Broccoli"],
		"answer": 1,
		"secret_id": "turnip"
	},
	{
		"prompt": "Tile 3 — Moveset Mastery:\nWhich move lets Bramble & Pip sprint straight up steep slopes without sliding?",
		"options": ["Roll Attack", "Ground Slam", "Strut Mode", "Seed Shot"],
		"answer": 2
	},
	{
		"prompt": "Tile 4 — Clara's Secret:\nWhat forbidden midnight snack does Lady Vexa sneak into the tower?",
		"options": ["Pickle-jam pancakes", "Cinnamon mud pie", "Salted frog flakes", "Toffee onions"],
		"answer": 0,
		"secret_id": "pancakes"
	},
	{
		"prompt": "Tile 5 — World Explorer:\nWhich world holds the towering lighthouse and turquoise swimming lagoon?",
		"options": ["Mossfang Marsh", "Frostbell Peak", "Skyroot Canopy", "Sunlit Cove"],
		"answer": 3
	},
	{
		"prompt": "Tile 6 — Clara's Secret:\nWhat silly toy makes mighty Lady Vexa shriek and hide?",
		"options": ["Toy trains", "Fluffy rubber ducks", "Paper hats", "Wooden tops"],
		"answer": 1,
		"secret_id": "ducks"
	},
	{
		"prompt": "Tile 7 — Final Challenge:\nHow many trapped Glimps hide inside each themed world?",
		"options": ["3", "4", "5", "8"],
		"answer": 2
	}
]

const VEXA_PHASE_LINES := {
	1: "You climbed my Spire and aced my quiz? Let's see how you dodge a sorceress's fizz!",
	2: "Enough of these seeds, you cheeky little pair! Try piercing my shield through the whistling air!",
	3: "Impossible! My mirror cracks! No—don't wake the Great Glimp Beacon!"
}
