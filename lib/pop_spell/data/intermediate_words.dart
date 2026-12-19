/// Curated 5-6 letter Intermediate words ported verbatim from intermediateWords.ts.
const String kRawIntermediateWords = r'''
TIGER|🐯|Striped big orange jungle cat
ZEBRA|🦓|Black and white striped runner
PANDA|🐼|Bamboo-eating black and white bear
HORSE|🐴|Fast galloping farm rider
WHALE|🐋|Giant ocean swimming mammal
SHARK|🦈|Ocean fish with sharp fins
EAGLE|🦅|Powerful soaring mountain bird
CAMEL|🐪|Desert animal with a hump
SNAKE|🐍|Long slithering legless reptile
MOUSE|🐭|Tiny squeaking furry rodent
SHEEP|🐑|Fluffy woolly farm animal
GOOSE|🪿|Honking white pond bird
OTTER|🦦|Playful river swimming mammal
KOALA|🐨|Sleepy gray tree-hugging marsupial
HIPPO|🦛|Heavy river animal with big jaws
RHINO|🦏|Thick-skinned animal with nose horn
LLAMA|🦙|Fluffy mountain pack animal
BISON|🦬|Shaggy horned grassland beast
SLOTH|🦥|Very slow hanging tree mammal
SKUNK|🦨|Black and white striped critter
MOOSE|🫎|Giant forest deer with wide antlers
HYENA|🐕|Spotted African savanna hunter
GECKO|🦎|Small wall-climbing tropical lizard
SQUID|🦑|Ocean creature with ten arms
SNAIL|🐌|Slow garden creature with spiral shell
CRANE|🐦|Tall wading bird with long legs
ROBIN|🐦|Songbird with a bright orange chest
RAVEN|🐦‍⬛|Large glossy black clever bird
STORK|🐦|Tall white bird with long beak
FINCH|🐦|Tiny cheerful chirping songbird
QUAIL|🐦|Small plump ground-dwelling bird
HERON|🐦|Patient fish-catching marsh bird
EGRET|🐦|Graceful white wetland wading bird
MACAW|🦜|Brightly colored tropical parrot
GUPPY|🐟|Tiny colorful aquarium fish
TROUT|🐟|Spotted freshwater stream fish
PERCH|🐟|Striped freshwater lake fish
BREAM|🐟|Flat silver pond fish
PRAWN|🦐|Curved tasty sea crustacean
CLOWN|🤡|Funny circus performer with red nose
QUEEN|👑|Royal ruler wearing a crown
NURSE|👩‍⚕️|Caring hospital helper
PILOT|🧑‍✈️|Person who flies an airplane
BAKER|🧑‍🍳|Person who bakes bread and cakes
GUARD|💂|Protector watching over a gate
SCOUT|🏕️|Explorer learning outdoor skills
COACH|📣|Teacher who trains a sports team
JUDGE|⚖️|Person who decides fair rules
MAYOR|🏛️|Elected leader of a city
AGENT|🕵️|Helper who handles special tasks
GUEST|🤝|Friendly visitor welcomed at home
CHILD|🧒|Young boy or girl
YOUTH|🧑|Young growing person
ADULT|🧑|Fully grown person
ELDER|👴|Wise older family member
UNCLE|👨|Brother of your mom or dad
NIECE|👧|Daughter of your brother or sister
BRIDE|👰|Happy woman getting married
GROOM|🤵|Happy man getting married
SAINT|😇|Very kind and holy person
ANGEL|👼|Heavenly winged messenger
GIANT|🏔️|Enormous storybook figure
FAIRY|🧚|Tiny magical winged sprite
WITCH|🧙‍♀️|Storybook spell caster with broom
DWARF|⛏️|Short storybook mountain miner
ROBOT|🤖|Smart metal helper machine
ALIEN|👽|Visitor from another planet
GHOST|👻|Spooky floating white spirit
APPLE|🍎|Crisp red or green orchard fruit
MANGO|🥭|Sweet juicy golden summer fruit
GRAPE|🍇|Small sweet fruit growing in bunches
LEMON|🍋|Sour bright yellow citrus fruit
PEACH|🍑|Fuzzy sweet pink-orange fruit
MELON|🍈|Big juicy summer vine fruit
BERRY|🫐|Small juicy colorful fruit
OLIVE|🫒|Small green or black salad fruit
GUAVA|🍐|Sweet green tropical fruit with pink inside
DATES|🌴|Sweet chewy desert palm fruits
ONION|🧅|Layered kitchen bulb that makes eyes water
CHILI|🌶️|Spicy red or green pepper
BEANS|🫘|Healthy pods full of little seeds
CORNS|🌽|Yellow sweet cob grains
WHEAT|🌾|Golden grain used to make flour
BREAD|🍞|Soft baked loaf for sandwiches
TOAST|🍞|Crisp warm browned bread slice
PIZZA|🍕|Cheesy round oven-baked treat
PASTA|🍝|Tasty boiled Italian noodles
CURRY|🍛|Rich spiced gravy eaten with rice
SALAD|🥗|Fresh bowl of crunchy vegetables
STEAK|🥩|Thick grilled savory slice
BACON|🥓|Crispy smoky breakfast strips
SAUCE|🥫|Flavorful liquid poured on food
GRAVY|🍲|Warm thick savory dinner topping
CREAM|🥛|Rich thick smooth dairy topping
SUGAR|🍬|Sweet white crystals for desserts
HONEY|🍯|Sweet golden syrup made by bees
CANDY|🍬|Sweet colorful bite-sized treat
DONUT|🍩|Sweet ring-shaped fried pastry
CAKES|🎂|Sweet frosted celebration bakes
SCONE|🥐|Soft crumbly tea-time biscuit
BAGEL|🥯|Chewy baked bread ring
WAFFLE|🧇|Crisp grid-patterned breakfast cake
SYRUP|🥞|Thick sweet pancake topping
COCOA|☕|Warm rich chocolate drink powder
JUICE|🧃|Fresh squeezed fruit drink
WATER|💧|Clear refreshing drink of life
SHAKE|🥤|Cold blended thick milk drink
DRINK|🥤|Refreshing beverage in a glass
LUNCH|🍱|Midday meal at school or home
FEAST|🍽️|Grand special celebration meal
SNACK|🍿|Quick light bite between meals
TABLE|🪑|Flat furniture with legs for meals
CHAIR|🪑|Seat with a back for sitting
COUCH|🛋️|Soft wide living room sofa
BENCH|🪑|Long wooden park seat
STOOL|🪑|Small backless seat to perch on
SHELF|📚|Flat wall board holding books
CLOCK|⏰|Wall or desk timepiece showing hours
WATCH|⌚|Small timepiece worn on your wrist
ALARM|⏰|Ringing morning wake-up bell
RADIO|📻|Box that plays broadcast music
PHONE|📱|Handheld device for calls and chats
LIGHT|💡|Bright glow chasing away dark
TORCH|🔦|Handheld battery beam in the dark
CANDLE|🕯️|Wax stick with a glowing flame
FRAME|🖼️|Border holding a favorite photo
GLASS|🥛|Clear drinking cup or window pane
PLATE|🍽️|Flat round dish for serving food
SPOON|🥄|Curved utensil for soup and cereal
KNIFE|🔪|Sharp kitchen cutting tool
LADLE|🥣|Deep long-handled soup server
WHISK|🥣|Wire kitchen tool for beating eggs
STOVE|🍳|Kitchen appliance for cooking pots
FRYING|🍳|Cooking food in a hot pan
BROOM|🧹|Long-handled brush for sweeping floors
MOPED|🛵|Small light motorized two-wheeler
BRUSH|🖌️|Bristled tool for hair or painting
TOWEL|🛁|Soft absorbent drying cloth
SHEET|🛏️|Thin smooth cloth covering a bed
QUILT|🛏️|Warm stitched patchwork bed cover
PILLOW|🛏️|Soft cushion resting under your head
BLIND|🪟|Window slats blocking bright sun
DRAPE|🪟|Long fabric curtain by a window
FLOOR|🏠|Flat surface you walk on indoors
PORCH|🏡|Covered entrance deck outside home
ATTIC|🏠|Top storage room under the roof
CELLAR|🏠|Cool underground storage room
PATIO|🏡|Paved sunny backyard seating area
FENCE|🚧|Wooden or metal yard boundary
HEDGE|🌿|Trimmed row of garden bushes
HOUSE|🏠|Cozy building where a family lives
CABIN|🪵|Small cozy wooden forest home
VILLA|🏡|Large sunny vacation home
MANOR|🏰|Grand historic country house
TOWER|🗼|Very tall narrow landmark building
STORE|🏪|Shop where you buy daily items
KIOSK|🏪|Small street booth selling snacks
HOTEL|🏨|Place where travelers rent rooms
MOTEL|🏨|Roadside inn for car travelers
PLAZA|🏙️|Open paved public town square
ARENA|🏟️|Big indoor hall for sports events
STAGE|🎭|Raised platform for actors and music
BOOTH|🎪|Small fair stall for games or tickets
SHIRT|👕|Buttoned or soft upper-body garment
PANTS|👖|Two-legged everyday lower garment
JEANS|👖|Sturdy blue denim trousers
SKIRT|👗|Flowing garment worn from the waist
DRESS|👗|One-piece outfit with a flowing hem
SCARF|🧣|Warm cloth wrapped around the neck
GLOVE|🧤|Warm hand cover with five fingers
BOOTS|🥾|Sturdy tall shoes for rain or hiking
SHOES|👟|Everyday footwear protecting feet
SOCKS|🧦|Soft knitted covers for your feet
CROWN|👑|Jeweled royal headwear
TIARA|👸|Sparkling curved princess headpiece
BERET|🧢|Soft round flat artist cap
CLOAK|🧥|Long flowing hooded outer cape
SHAWL|🧣|Warm draped shoulder wrap
APRON|👨‍🍳|Kitchen cover keeping clothes clean
BADGE|📛|Pinned emblem showing a role
PURSE|👜|Small handbag carrying coins
TRUNK|🧳|Large sturdy travel chest
POUCH|👝|Small zippered pocket bag
CHAIN|⛓️|Linked metal loops joined together
PEARL|🦪|Smooth shiny white gem from shells
JEWEL|💎|Precious cut sparkling gemstone
TOPAZ|💎|Golden yellow shiny gemstone
AMBER|🟠|Warm golden fossil tree resin
CORAL|🪸|Colorful underwater ocean reef rock
IVORY|🎹|Smooth creamy white piano color
STEEL|⚙️|Very strong shiny gray metal
BRASS|🎺|Warm gold-colored trumpet metal
STONE|🪨|Hard natural rock from the ground
BRICK|🧱|Baked clay block for building walls
CHALK|🖍️|Soft white stick writing on boards
PAINT|🎨|Liquid color brushed onto paper
CRAYON|🖍️|Waxy colored drawing stick
RULER|📏|Straight marked tool for measuring
PAPER|📄|Thin white sheet for writing
CHART|📊|Visual diagram showing clear facts
GRAPH|📈|Lines or bars comparing numbers
GLOBE|🌍|Round spinning model of Earth
ATLAS|🗺️|Book filled with world maps
NOVEL|📖|Long printed chapter storybook
COMIC|💬|Illustrated speech-bubble story
DIARY|📓|Private daily notebook of thoughts
NOTES|📝|Short written reminders to study
ESSAY|✍️|Short organized written composition
POEMS|📜|Rhyming verses expressing feelings
STORY|📚|Tale with characters and events
FABLE|🦊|Short animal tale with a lesson
TITLE|🏷️|Main heading name of a book
INDEX|📖|Alphabetical guide at book back
TOPIC|💡|Main subject being discussed
CLASS|🏫|Group of students learning together
GRADE|📝|School year level or test mark
STUDY|📚|Careful reading to learn new things
LEARN|🧠|Gain new knowledge and skills
TEACH|👩‍🏫|Help others understand a topic
WRITE|✍️|Form letters and words on paper
SPELL|🔤|Say or write letters in right order
COUNT|🔢|Say numbers one after another
SOLVE|🧩|Find the right answer to a puzzle
THINK|💭|Use your mind to form ideas
DREAM|💤|Stories your mind sees while asleep
SMILE|😊|Happy upward curve of your lips
LAUGH|😂|Joyful sound when something is funny
CHEER|📣|Shout happily for your favorite team
DANCE|💃|Move your body to happy music
MUSIC|🎵|Pleasant arrangement of melody and beat
PIANO|🎹|Big black-and-white keyed instrument
FLUTE|🪈|Slender wind pipe blown sideways
DRUMS|🥁|Round instruments tapped with sticks
BANJO|🪕|Round-bodied plucked string instrument
ORGAN|🎹|Large pipe or keyboard music box
CELLO|🎻|Large upright bowed string instrument
VIOLA|🎻|Medium bowed wooden string instrument
TEMPO|⏱️|Fast or slow speed of a song
CHORD|🎶|Three or more notes played together
LYRIC|🎤|Sung words of a favorite song
OPERA|🎭|Musical play where actors sing lines
CHOIR|🎶|Group of singers performing together
MOVIE|🎬|Big-screen filmed story
SCENE|🎬|One part of a play or film
ACTOR|🎭|Person performing a role on stage
MAGIC|🪄|Amazing tricks that surprise everyone
TRICK|🎩|Clever surprise move or illusion
PRIZE|🏆|Reward won in a contest
MEDAL|🏅|Shiny round ribbon award
TROPHY|🏆|Golden cup won by champions
SCORE|🔢|Total points earned in a game
MATCH|⚽|Friendly contest between two teams
SPORT|🏅|Active physical game with rules
RELAY|🏃|Team running race passing a baton
CHESS|♟️|Classic strategy board game with kings
DARTS|🎯|Pointed arrows thrown at a target
SKATE|⛸️|Glide smoothly on ice or wheels
SWING|🛝|Hanging playground seat going back and forth
SLIDE|🛝|Smooth tilted playground chute
CLIMB|🧗|Move upward using hands and feet
CATCH|⚾|Grab a flying ball in midair
THROW|🏀|Toss a ball through the air
CYCLE|🚲|Ride a two-wheeled pedal bike
TRACK|🏃|Oval lane where runners race
FIELD|🏟️|Wide grassy space for outdoor games
COURT|🏀|Marked flat area for tennis or hoops
TRAIN|🚂|Long linked carriages riding rails
PLANE|✈️|Winged aircraft flying high in sky
TRUCK|🚚|Big cargo vehicle hauling heavy loads
LORRY|🚛|Large freight truck on highways
FERRY|⛴️|Boat carrying cars across water
YACHT|🛥️|Sleek white sailing leisure boat
CANOE|🛶|Narrow boat paddled by hand
KAYAK|🛶|Small pointed boat with double paddle
BARGE|🚢|Flat-bottomed river cargo boat
WAGON|🛒|Four-wheeled cart pulled along
CARGO|📦|Goods shipped by plane or ship
ROUTE|🗺️|Chosen path from start to finish
TRAIL|🥾|Marked walking path in nature
BRAKE|🛑|Pedal or lever stopping wheels
WHEEL|🛞|Round spinning circle that rolls
MOTOR|⚙️|Engine that powers a machine
PEDAL|🚲|Foot lever pushed to move forward
CLOUD|☁️|Fluffy white mass floating in sky
STORM|⛈️|Strong wind with thunder and rain
RAINY|🌧️|Wet weather with falling droplets
SNOWY|❄️|Cold weather with soft white flakes
WINDY|💨|Breezy weather blowing leaves around
SUNNY|☀️|Bright warm weather with clear skies
FOGGY|🌫️|Misty air making far things hazy
FROST|❄️|Thin sparkly morning ice on grass
SLEET|🌨️|Icy mixture of rain and snow
FLOOD|🌊|Overflowing water covering dry land
WAVES|🌊|Rolling ocean swells hitting shore
BEACH|🏖️|Sandy sunny edge beside the sea
COAST|🌊|Land right next to the ocean
CLIFF|🏔️|Steep high rocky wall by sea
RIVER|🏞️|Long flowing stream reaching the sea
CREEK|💧|Small winding shallow forest stream
BROOK|💧|Gentle bubbling little stream
MARSH|🌿|Soft wet grassy wetland area
SWAMP|🐊|Watery forest filled with reeds
OASIS|🌴|Green palm water spot in desert
VALLEY|🏞️|Low green land between tall hills
RIDGE|⛰️|Long narrow crest along a mountain
MOUNT|🏔️|Tall rising peak touching clouds
EARTH|🌍|Our living blue-and-green home planet
WORLD|🌎|All lands and people across Earth
SPACE|🌌|Vast starry expanse beyond our sky
ORBIT|🪐|Curved path a planet follows
COMET|☄️|Icy space traveler with bright tail
SOLAR|☀️|Powered by energy from the sun
LUNAR|🌙|Relating to our bright night moon
VENUS|🪐|Brightest shining neighbor planet
PLUTO|🪐|Tiny icy dwarf world far out
PLANT|🪴|Living green organism growing in soil
TREES|🌳|Tall woody plants with leafy crowns
GRASS|🌱|Soft green blades covering parks
LEAFS|🍃|Green flat parts catching sunlight
PETAL|🌸|Soft colorful part of a blossom
BLOOM|🌺|Flower opening wide in spring
LOTUS|🪷|Sacred pink water flower of India
DAISY|🌼|Cheerful white flower with yellow center
TULIP|🌷|Cup-shaped bright spring flower
LILAC|🪻|Sweet-scented pale purple spring bloom
POPPY|🌺|Bright red papery meadow flower
PANSY|🌸|Velvety garden flower with cute faces
MAPLE|🍁|Tree with star-shaped autumn leaves
CEDAR|🌲|Fragrant tall evergreen wood tree
BIRCH|🌳|Slender tree with papery white bark
ASPEN|🌳|Tree with fluttering golden leaves
PALMS|🌴|Tall tropical trees with feathery tops
FERNS|🌿|Feathery green shade-loving plants
MOSSY|🌿|Covered in soft green damp carpet
ACORN|🌰|Little nut dropped by oak trees
SEEDS|🌱|Tiny kernels that sprout new plants
ROOTS|🌱|Underground parts drinking soil water
STEMS|🌿|Upright stalks supporting leaves
THORN|🌹|Sharp little point on a rose stem
WOODS|🌲|Peaceful area packed with tall trees
GROVE|🌳|Small cozy cluster of fruit trees
GREEN|🟢|Fresh color of leaves and grass
WHITE|⚪|Bright pure color of fresh snow
BLACK|⚫|Deep dark color of night sky
BROWN|🟤|Warm earthy color of tree bark
BEIGE|🤎|Soft pale sandy tan shade
MAUVE|🟣|Soft muted dusty purple shade
SEVEN|7️⃣|Number right after six
EIGHT|8️⃣|Number of spider legs
THREE|3️⃣|Number of sides on a triangle
FIFTY|5️⃣|Half of one hundred
SIXTY|6️⃣|Minutes in one full hour
FORTY|4️⃣|Four tens counted together
FIRST|🥇|Coming ahead of everyone else
THIRD|🥉|Position right after second
FIFTH|5️⃣|Position after fourth in line
SIXTH|6️⃣|Position right after fifth
TENTH|🔟|Position after ninth in order
TWICE|✌️|Happening two times in a row
MONTH|📅|One of twelve parts of a year
MARCH|📅|Third month welcoming spring
APRIL|🌧️|Fourth month of spring showers
TODAY|📆|This very day happening now
NIGHT|🌙|Dark quiet time for sleeping
EARLY|🌅|Happening ahead of usual time
DAILY|📆|Happening every single day
HOURS|⏰|Sixty-minute blocks of a day
HAPPY|😄|Feeling joyful and full of cheer
BRAVE|🦁|Facing scary things with courage
SMART|🧠|Quick to learn and understand
QUIET|🤫|Making very little or no noise
FUNNY|😂|Making everyone giggle and laugh
SWEET|🍬|Kind-hearted or sugary in taste
PROUD|🏅|Feeling pleased after doing well
EAGER|🤩|Excited and ready to begin
LOYAL|🐶|Faithful and always standing by friends
NOBLE|👑|Honorable, generous, and fair
LUCKY|🍀|Having good fortune come your way
JOLLY|🎅|Full of hearty cheerful merriment
MERRY|🎉|Bright, festive, and full of joy
SHINY|✨|Reflecting bright sparkling light
CLEAN|🧼|Fresh, neat, and free of dirt
FRESH|🌿|Brand new, crisp, and cool
CRISP|🍎|Firm and pleasantly crunchy
JUICY|🍊|Full of sweet refreshing liquid
TASTY|😋|Delicious and yummy to eat
SPICY|🌶️|Warm and zesty with strong seasoning
SALTY|🥨|Tasting like sea minerals
SOURY|🍋|Tangy and sharp like citrus
WARMY|☀️|Gently heated and cozy
CHILL|❄️|Cool, calm, and slightly cold
RAPID|⚡|Moving very quickly and briskly
SWIFT|🦅|Speedy and graceful in motion
QUICK|💨|Done in just a short moment
BRIEF|⏱️|Lasting only a short while
GRAND|🏰|Big, impressive, and wonderful
LARGE|🐘|Big in size or amount
BROAD|🛣️|Very wide from side to side
HEAVY|🏋️|Weighing a lot to lift up
ROUND|⚽|Shaped smoothly like a ball
SHARP|✏️|Having a fine cutting point
BLUNT|🪨|Dull without a sharp edge
SOLID|🧱|Firm, sturdy, and not hollow
EMPTY|🫙|Having nothing left inside
CLEAR|💎|Easy to see straight through
BRIGHT|☀️|Shining strongly with light
BEGIN|🚦|Start doing something new
BUILD|🏗️|Put pieces together to make things
CARRY|📦|Hold and move something along
CHASE|🏃|Run fast trying to reach someone
CHECK|✅|Inspect carefully to be sure
CLOSE|🚪|Shut a door or lid neatly
COVER|☂️|Place something over to protect
CRAFT|🎨|Create handmade art with skill
DRIVE|🚗|Steer a car safely on roads
ENJOY|🎉|Have a great fun time doing
ENTER|🚪|Step inside a room or building
FETCH|🐕|Go get something and bring back
FLOAT|🎈|Stay up lightly on water or air
FOCUS|🎯|Pay close steady attention
GLIDE|🦅|Move smoothly without much effort
GRASP|🤝|Hold tightly with your hand
GREET|👋|Say hello warmly to someone
GUIDE|🧭|Show someone the right way
HURRY|🏃|Move fast when short on time
LEAVE|🚶|Go away from a place
OFFER|🎁|Hold out something kindly to share
ORDER|📋|Arrange neatly or ask for food
PAUSE|⏸️|Stop briefly before continuing
PEACE|🕊️|Calm harmony without fighting
PLACE|📍|Particular spot or location
POINT|👉|Aim a finger to show direction
PRESS|👇|Push down firmly on a button
PRINT|🖨️|Put ink words onto clean paper
PROVE|🔍|Show clearly that something is true
REACH|🙌|Stretch out to touch or arrive
RELAX|🛋️|Rest calmly after hard work
REPLY|💬|Answer back to a message
SERVE|🍽️|Bring food politely to guests
SHAPE|🔷|Outer form like circle or square
SHARE|🤝|Split kindly so others get some
SHINE|🌟|Give off bright steady light
SHOUT|🗣️|Call out in a very loud voice
SLEEP|😴|Rest peacefully with eyes closed
SLICE|🍕|Cut a neat flat piece off
SMELL|👃|Notice scents using your nose
SPEAK|🗣️|Say words aloud clearly
SPEND|💰|Use money or time on something
STAND|🧍|Stay upright on both feet
START|🏁|Begin a race or new task
STEAM|💨|Hot misty vapor from boiling water
STEER|🛞|Guide the direction of a vehicle
STICK|🪵|Slender fallen tree branch
STILL|🤫|Calm and not moving at all
STUFF|📦|Pack items tightly inside
SWEEP|🧹|Clean dust off floors with broom
TASTE|👅|Sense flavor on your tongue
THANK|🙏|Express warm gratitude kindly
TOUCH|👆|Feel gently with your fingers
TRACE|✏️|Copy outlines through thin paper
TRADE|🔄|Swap one item for another
TREAT|🍦|Special tasty snack or reward
TRUST|🤝|Believe someone is honest and safe
TWIST|🌀|Turn in opposite directions
UNITE|🤝|Join together as one team
VISIT|🏠|Go spend time with friends
VOICE|🎤|Sound made when speaking or singing
WAIST|👖|Middle part of body above hips
WEIGH|⚖️|Measure how heavy something is
WHIRL|🌪️|Spin around very fast in circles
WORTH|💎|Value or usefulness of something
YIELD|🚦|Slow down and let others pass
MONKEY|🐒|Playful long-tailed tree climber
RABBIT|🐇|Fluffy hopper with long ears
DONKEY|🫏|Sturdy long-eared farm helper
TURTLE|🐢|Slow reptile wearing a hard shell
LIZARD|🦎|Scaly four-legged sunny reptile
PARROT|🦜|Bright talking tropical bird
PIGEON|🐦|Friendly gray city park bird
FALCON|🦅|Fastest diving bird in the sky
TOUCAN|🦜|Jungle bird with huge colorful beak
ALPACA|🦙|Fluffy wool-giving Andean animal
WALRUS|🦭|Whiskered arctic mammal with tusks
BEAVER|🦫|Dam-building flat-tailed river mammal
BADGER|🦡|Burrowing black-and-white forest mammal
FERRET|🦦|Long playful slender furry pet
GERBIL|🐹|Small desert hopping pet rodent
IGUANA|🦎|Large green leafy tropical lizard
SALMON|🐟|Pink fish swimming upstream
SHRIMP|🦐|Small pink ocean swimmer
OYSTER|🦪|Shellfish that grows shiny pearls
MUSSEL|🦪|Dark blue ocean rock shellfish
SPIDER|🕷️|Eight-legged clever web spinner
BEETLE|🪲|Hard-shelled crawling garden bug
MANTIS|🦗|Green praying garden insect
CICADA|🦗|Singing summer tree-bark insect
HORNET|🐝|Large striped buzzing stinging wasp
EARWIG|🪲|Tiny garden bug with tail pincers
BANANA|🍌|Curved yellow peelable fruit
ORANGE|🍊|Juicy round citrus fruit
CHERRY|🍒|Small bright red pitted fruit
PAPAYA|🥭|Sweet orange tropical melon fruit
LYCHEE|🍒|Sweet white fruit with bumpy red skin
TOMATO|🍅|Juicy red fruit used in salads
POTATO|🥔|Starchy brown underground tuber
CARROT|🥕|Crunchy orange underground root
RADISH|🌶️|Crisp peppery red or white root
GARLIC|🧄|Strong flavorful white kitchen cloves
GINGER|🫚|Warm zesty brown spice root
CELERY|🥬|Crunchy pale green salad stalks
TURNIP|🥬|Round purple-and-white root veggie
PEPPER|🫑|Crisp sweet bell garden veggie
SQUASH|🎃|Hearty autumn garden gourd
PEANUT|🥜|Crunchy pod nut used in butter
ALMOND|🌰|Crunchy oval healthy tree nut
WALNUT|🌰|Wrinkled brain-shaped crunchy nut
CASHEW|🥜|Curved creamy tropical nut
RAISIN|🍇|Sweet dried wrinkled grape
COOKIE|🍪|Sweet baked round biscuit treat
MUFFIN|🧁|Soft domed baked breakfast cake
DONUTS|🍩|Glazed sweet ring-shaped treats
NOODLE|🍜|Long thin slurpy pasta strand
BURGER|🍔|Patty tucked inside a soft bun
CHEESE|🧀|Savory yellow dairy slice
BUTTER|🧈|Smooth yellow spread made from cream
YOGURT|🥣|Cool creamy healthy cultured dairy
PICKLE|🥒|Tangy spiced preserved cucumber
SCONES|🥐|Warm baked British tea cakes
DOCTOR|🩺|Medical helper who cures illness
FARMER|🧑‍🌾|Person growing crops on fields
DRIVER|🚗|Person steering a bus or car
SINGER|🎤|Artist performing songs with voice
DANCER|💃|Performer moving gracefully to music
ARTIST|🎨|Creative person who paints or draws
WRITER|✍️|Author creating books and stories
AUTHOR|📚|Creator who writes published books
LAWYER|⚖️|Expert who explains laws in court
TAILOR|🧵|Skilled maker stitching neat clothes
BARBER|💈|Person who trims hair neatly
WAITER|🍽️|Friendly helper serving restaurant meals
PIRATE|🏴‍☠️|Storybook sea treasure hunter
KNIGHT|🛡️|Armored storybook castle defender
PRINCE|🤴|Royal son of a king and queen
WIZARD|🧙|Storybook mage with pointed hat
FRIEND|🤝|Close pal you love playing with
FATHER|👨|Loving dad in a family
MOTHER|👩|Loving mom in a family
SISTER|👧|Girl sibling in your family
COUSIN|🧑‍🤝‍🧑|Child of your aunt or uncle
PERSON|🧑|Single human being
PEOPLE|👥|Group of human beings together
FAMILY|👨‍👩‍👧‍👦|Parents, kids, and close relatives
SCHOOL|🏫|Place where students learn every day
OFFICE|🏢|Workplace with desks and computers
MARKET|🛒|Busy place selling fresh produce
BAKERY|🥐|Shop smelling of warm fresh bread
CINEMA|🎬|Dark hall showing big movies
MUSEUM|🏛️|Building displaying art and history
TEMPLE|🛕|Peaceful sacred place of worship
CHURCH|⛪|Quiet spire building for prayer
MOSQUE|🕌|Domed sacred house of prayer
CASTLE|🏰|Old stone fortress with towers
PALACE|🏰|Grand royal home of kings
BRIDGE|🌉|Roadway crossing over a river
TUNNEL|🚇|Underground passage through a hill
HARBOR|⚓|Sheltered port where ships dock
ISLAND|🏝️|Piece of land surrounded by water
DESERT|🏜️|Dry sandy land with scarce rain
FOREST|🌲|Large wild land thick with trees
JUNGLE|🌴|Dense warm tropical rainforest
CANYON|🏜️|Deep steep-walled river gorge
''';
