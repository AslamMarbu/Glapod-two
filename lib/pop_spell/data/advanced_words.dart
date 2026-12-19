/// Curated 7-10 letter Advanced words ported verbatim from advancedWords.ts.
const String kRawAdvancedWords = r'''
ELEPHANT|🐘|Huge gentle gray land giant with long trunk
GIRAFFE|🦒|Tallest spotted animal with very long neck
PENGUIN|🐧|Black and white swimming bird from icy lands
DOLPHIN|🐬|Smart playful jumping ocean mammal
OCTOPUS|🐙|Clever sea creature with eight wiggly arms
PEACOCK|🦚|India's national bird with bright tail feathers
PANTHER|🐆|Sleek black quiet jungle cat
LEOPARD|🐆|Spotted fast tree-climbing wild cat
CHEETAH|🐆|Fastest running spotted land animal
GORILLA|🦍|Big gentle strong jungle ape
KANGAROO|🦘|Bouncing Australian animal with front pouch
HAMSTER|🐹|Cute chubby-cheeked furry wheel runner
SQUIRREL|🐿️|Bushy-tailed tree climber loving nuts
RACCOON|🦝|Clever masked furry night critter
MEERKAT|🐾|Upright desert lookout mammal
CARIBOU|🦌|Migrating northern tundra reindeer
BUFFALO|🐃|Strong dark horned farm and wild grazer
GAZELLE|🦌|Graceful swift leaping antelope
WARTHOG|🐗|Tusked wild savanna pig
MANATEE|🦭|Gentle slow-swimming sea cow
NARWHAL|🐋|Arctic whale with long spiral tusk
PELICAN|🐦|Coastal bird with roomy fish pouch
FLAMINGO|🦩|Tall pink wading bird standing on one leg
ROOSTER|🐓|Proud farm bird crowing at dawn
SPARROW|🐦|Tiny cheerful brown backyard bird
SWALLOW|🐦|Graceful forked-tail swooping bird
SEAGULL|🐦|White coastal bird soaring above waves
OSTRICH|🐦|Largest fast-running flightless bird
BLUEJAY|🐦|Bright blue crested woodland bird
KINGFISHER|🐦|Colorful diving river fish hunter
WOODPECKER|🐦|Forest bird tapping tree trunks
GOLDFISH|🐟|Shiny orange bowl swimmer
STARFISH|⭐|Five-armed ocean floor creature
LOBSTER|🦞|Large clawed red ocean crustacean
JELLYFISH|🪼|Glowing floating sea umbrella creature
SEAHORSE|🐴|Tiny upright curled-tail ocean fish
TORTOISE|🐢|Slow land reptile with domed shell
CHAMELEON|🦎|Color-changing tree lizard
CROCODILE|🐊|Long scaly river reptile with strong jaws
ALLIGATOR|🐊|Wide-snouted swamp reptile
LADYBUG|🐞|Tiny red spotted garden beetle
FIREFLY|✨|Summer evening bug with glowing tail
CRICKET|🦗|Chirping leaping night insect
TERMITES|🐜|Tiny wood-eating colony insects
MOSQUITO|🦟|Buzzing tiny summer biting insect
DRAGONFLY|🪰|Fast shimmering four-winged pond flyer
BUTTERFLY|🦋|Colorful fluttering flower insect
HONEYBEE|🐝|Busy striped golden nectar collector
BUMBLEBEE|🐝|Fuzzy round buzzing garden pollinator
CENTIPEDE|🐛|Fast crawling bug with many tiny legs
SCORPION|🦂|Desert crawler with curved tail
PINEAPPLE|🍍|Spiky sweet golden tropical fruit
BLUEBERRY|🫐|Tiny round sweet indigo fruit
RASPBERRY|🍓|Sweet tangy ruby bumpy fruit
STRAWBERRY|🍓|Sweet red heart-shaped seeded fruit
WATERMELON|🍉|Huge green striped juicy pink summer fruit
TANGERINE|🍊|Sweet easy-peel small orange citrus
APRICOT|🍑|Soft velvety golden stone fruit
AVOCADO|🥑|Creamy green salad fruit with big pit
COCONUT|🥥|Hard tropical palm shell with sweet water
JACKFRUIT|🍈|Giant bumpy sweet green tropical fruit
STARFRUIT|⭐|Tangy yellow tropical fruit sliced into stars
GRAPEFRUIT|🍊|Large tangy pink breakfast citrus
BLACKBERRY|🫐|Dark glossy sweet cluster fruit
CRANBERRY|🍒|Tart tiny red holiday fruit
CUSTARD|🍮|Smooth sweet creamy vanilla dessert
PUDDING|🍮|Soft spoonable sweet bowl treat
PANCAKE|🥞|Flat golden griddled breakfast round
CUPCAKE|🧁|Mini frosted celebration treat in paper cup
BROWNIE|🍫|Rich fudgy chocolate baked square
BISCUIT|🍪|Crisp sweet tea-time baked snack
CRACKER|🍘|Thin crispy savory baked wafer
POPCORN|🍿|Fluffy popped movie-night kernels
PRETZEL|🥨|Twisted golden baked snack knot
CHOCOLATE|🍫|Rich sweet cocoa bar loved by kids
CARAMEL|🍬|Warm golden melted sugar candy
LOLLIPOP|🍭|Sweet hard candy mounted on a stick
ICECREAM|🍨|Cold creamy scooped frozen treat
MILKSHAKE|🥤|Chilled frothy blended dairy drink
LEMONADE|🍋|Cool sweet-and-sour yellow summer drink
SMOOTHIE|🥤|Thick blended cold fruit drink
SANDWICH|🥪|Tasty fillings layered between bread slices
SPAGHETTI|🍝|Long twirly noodles with red sauce
MACARONI|🧀|Curved little hollow pasta tubes
DUMPLING|🥟|Steamed soft dough pocket with tasty filling
NOODLES|🍜|Warm savory slurpy bowl strands
OMELETTE|🍳|Fluffy folded pan-cooked eggs
PORRIDGE|🥣|Warm comforting breakfast grain bowl
CEREALS|🥣|Crunchy morning flakes eaten with milk
CHAPATI|🫓|Soft warm round Indian flatbread
PARATHA|🫓|Flaky pan-cooked layered Indian flatbread
BIRYANI|🍛|Fragrant spiced Indian rice dish
SAMOSAS|🥟|Crispy golden triangle savory snacks
CHUTNEY|🥣|Flavorful spiced Indian dipping side
MUSTARD|🌱|Tiny popping seeds or yellow burger sauce
KETCHUP|🍅|Sweet tangy red tomato dipping sauce
PICKLES|🥒|Tangy spiced jar treats served with meals
SPINACH|🥬|Healthy dark green leafy vegetable
CABBAGE|🥬|Crunchy round layered green veggie
LETTUCE|🥬|Crisp leafy greens used in burgers
PUMPKIN|🎃|Big round orange autumn vegetable
BROCCOLI|🥦|Green tree-shaped crunchy vegetable
CUCUMBER|🥒|Cool crisp green watery salad veggie
EGGPLANT|🍆|Glossy purple garden vegetable
CAPSICUM|🫑|Crunchy sweet bell vegetable
BEETROOT|🥗|Deep ruby earthy sweet root vegetable
CORIANDER|🌿|Fragrant fresh green leaves chopped in curries
PARSLEY|🌿|Fresh curly green garnish herb
OREGANO|🌿|Aromatic pizza topping leaf herb
CINNAMON|🪵|Sweet warm fragrant brown bark spice
CARDAMOM|🌿|Fragrant green sweet spice pods
TURMERIC|🟡|Bright golden Indian cooking spice
SAFFRON|🌺|Precious fragrant golden spice threads
PEANUTS|🥜|Crunchy roasted shell snacks
PISTACHIO|🥜|Tasty green nut inside split shell
ALMONDS|🌰|Crunchy healthy oval tree nuts
CASHEWS|🥜|Rich creamy curved tropical nuts
WALNUTS|🌰|Brain-shaped crunchy brown nuts
TEACHER|👩‍🏫|Kind guide helping students learn at school
STUDENT|🧑‍🎓|Young learner studying in class
DENTIST|🦷|Friendly specialist keeping teeth healthy
CHEMIST|🧪|Expert who mixes medicines and formulas
PAINTER|🎨|Artist creating colorful pictures
CAPTAIN|🧑‍✈️|Leader steering a ship or sports team
SOLDIER|🪖|Brave uniformed national protector
FIREMAN|🧑‍🚒|Brave hero putting out flames
POSTMAN|📬|Friendly carrier delivering letters
PLUMBER|🔧|Skilled worker fixing water pipes
CARPENTER|🪚|Craftsperson building wooden furniture
GARDENER|🧑‍🌾|Person who cares for blooming plants
MANAGER|💼|Person organizing a team smoothly
DIRECTOR|🎬|Creative boss guiding a movie shoot
SPEAKER|🎤|Person giving a talk to an audience
ATHLETE|🏃|Trained competitor in active sports
SWIMMER|🏊|Person gliding quickly through water
CYCLIST|🚴|Rider pedaling swiftly on two wheels
CLIMBER|🧗|Adventurer scaling tall rocky peaks
EXPLORER|🧭|Traveler discovering unknown lands
INVENTOR|💡|Creative mind designing brand-new tools
SCIENTIST|🔬|Researcher testing nature's mysteries
ASTRONAUT|🧑‍🚀|Space explorer orbiting far above Earth
DETECTIVE|🕵️|Sharp thinker solving tricky clues
MAGICIAN|🎩|Performer pulling rabbits out of hats
ACROBAT|🤸|Agile circus artist flipping through air
JUGGLER|🤹|Entertainer tossing balls smoothly in air
MUSICIAN|🎸|Skilled artist playing instruments
DRUMMER|🥁|Performer keeping steady concert beats
PIANIST|🎹|Artist playing melodies on keys
VIOLINIST|🎻|Musician playing songs with a bow
BALLERINA|🩰|Graceful dancer spinning on tiptoes
PRINCESS|👸|Royal daughter wearing a sparkling tiara
EMPEROR|👑|Grand ruler of a mighty empire
BROTHER|👦|Boy sibling in your family
GRANDMA|👵|Loving mother of your parent
GRANDPA|👴|Loving father of your parent
NEIGHBOR|🏡|Friendly person living right next door
PARTNER|🤝|Teammate working closely with you
VISITOR|👋|Welcomed guest stopping by to say hi
STRANGER|🧑|Person you have not met before
CLASSMATE|🧑‍🤝‍🧑|Friend studying in your same room
PLAYMATE|🎈|Buddy you enjoy games with
TEAMMATE|⚽|Player on your very same side
BEDROOM|🛏️|Cozy home room for sleeping at night
KITCHEN|🍳|Warm home room where meals are cooked
BATHROOM|🛁|Tiled room for washing and brushing teeth
HALLWAY|🚪|Long indoor path linking rooms
BALCONY|🌇|Outdoor railed deck attached upstairs
CHIMNEY|🏠|Tall brick pipe letting smoke escape
CEILING|🏠|Overhead flat top surface of a room
CURTAIN|🪟|Hanging cloth drawn across a window
BLANKET|🛏️|Soft warm cozy covering on a bed
CUSHION|🛋️|Soft stuffed pillow on a sofa
MATTRESS|🛏️|Soft thick padded bed support
CABINET|🗄️|Cupboard with doors storing dishes
CUPBOARD|🚪|Shelved closet holding plates or snacks
DRAWERS|🗄️|Sliding storage boxes inside a chest
BOOKCASE|📚|Tall shelved furniture holding books
ARMCHAIR|🪑|Cozy padded seat with side rests
DOORBELL|🔔|Chime button outside the front door
DOORMAT|🏠|Rough pad for wiping muddy shoes
LANTERN|🏮|Glowing handled outdoor light
TOASTER|🍞|Kitchen gadget making warm crisp bread
BLENDER|🥤|Whirring kitchen jar mixing smoothies
FREEZER|🧊|Icy kitchen box keeping treats frozen
TEACUPS|☕|Small handled cups for warm tea
SAUCERS|🍽️|Little plates sitting under teacups
PLATTER|🍽️|Big serving dish for family feasts
PITCHER|🫗|Large pouring jug for cold water
THERMOS|🥤|Insulated flask keeping drinks warm
NAPKINS|🧻|Folded paper squares beside plates
SCISSORS|✂️|Two-bladed tool cutting neat paper
STAPLER|📎|Desk tool fastening papers together
COMPASS|🧭|Magnetic tool pointing toward north
CALENDAR|📅|Chart showing days, weeks, and months
NOTEBOOK|📓|Bound lined pages for class writing
TEXTBOOK|📘|Main study book for a school subject
BACKPACK|🎒|Strapped bag worn on your shoulders
LUNCHBOX|🍱|Carry case holding your midday meal
SHARPENER|✏️|Small tool giving pencils a fine tip
BLACKBOARD|🏫|Dark wall board written on with chalk
CLASSROOM|🏫|School room filled with student desks
LIBRARY|📚|Quiet building full of borrowable books
SCIENCE|🔬|Study of nature, space, and experiments
HISTORY|🏛️|Stories of people and times long ago
ENGLISH|📖|Global language of stories and poems
GRAMMAR|📝|Rules showing how sentences fit together
ALGEBRA|➗|Math using letters for unknown numbers
BIOLOGY|🧬|Study of living plants and animals
PHYSICS|⚛️|Study of motion, light, and energy
GEOGRAPHY|🌍|Study of maps, rivers, and countries
DRAWING|🎨|Art made with pencils or crayons
PAINTING|🖼️|Colorful picture made with brushes
ORIGAMI|🦢|Japanese art of folding paper shapes
CONCERT|🎵|Live musical show on a big stage
THEATER|🎭|Hall where plays and dramas are performed
CARNIVAL|🎡|Joyful fair with rides and bright lights
FESTIVAL|🪔|Happy community celebration with lights
HOLIDAY|🎉|Special joyful day off from school
BIRTHDAY|🎂|Yearly celebration of the day you were born
WEDDING|💒|Happy ceremony celebrating marriage
VACATION|🏖️|Fun family break traveling away
JOURNEY|🚆|Long exciting trip from place to place
AIRPORT|✈️|Busy terminal where planes take off
STATION|🚉|Stop where trains pick up passengers
RAILWAY|🛤️|Metal tracks guiding speeding trains
HIGHWAY|🛣️|Wide fast road linking big cities
SUBWAYS|🚇|Fast trains zooming underground
TROLLEY|🚋|Electric streetcar riding city rails
BICYCLE|🚲|Two-wheeled human-powered ride
SCOOTER|🛴|Two-wheeled footboard pushed or motorized
TRACTOR|🚜|Big powerful farm field vehicle
AMBULANCE|🚑|Speedy medical van with flashing sirens
FIRETRUCK|🚒|Red emergency truck carrying long ladders
HELICOPTER|🚁|Spinning-blade aircraft hovering in air
AIRPLANE|✈️|Winged jet soaring above the clouds
SAILBOAT|⛵|Wind-powered vessel with white sails
SUBMARINE|🚢|Underwater craft diving deep below waves
BALLOON|🎈|Colorful floating rubber globe you pop!
WHISTLE|😗|Tiny pipe blown by a sports referee
TRUMPET|🎺|Shiny brass horn blown in a parade
DRUMSET|🥁|Collection of rhythm instruments and cymbals
UKULELE|🎸|Small cheerful four-string Hawaiian guitar
KEYBOARD|🎹|Row of musical or typing keys
COMPUTER|💻|Smart electronic machine for work and games
MONITOR|🖥️|Bright display screen on a desk
PRINTER|🖨️|Desk machine putting ink onto paper
BATTERY|🔋|Power cell running toys and torches
CHARGER|🔌|Cord refilling phone or tablet power
HEADSET|🎧|Cushioned earpieces for clear listening
ANTENNA|📡|Metal rod receiving wireless signals
WEBSITE|🌐|Page you visit on the internet
MESSAGE|💬|Written note sent to a friend
PICTURE|🖼️|Captured photo or drawn image
RAINBOW|🌈|Seven-colored glowing arc after rain
THUNDER|⛈️|Loud booming rumble during a storm
LIGHTNING|⚡|Bright zig-zag flash in stormy skies
SUNRISE|🌅|Golden morning moment the sun appears
SUNSHINE|☀️|Warm cheerful bright light from above
MOONLIGHT|🌙|Soft silvery glow on clear nights
STARLIGHT|✨|Gentle twinkling shine from distant stars
SNOWMAN|⛄|Fun stacked winter figure with carrot nose
SNOWBALL|❄️|Round packed handful of chilly snow
ICICLES|🧊|Hanging pointed spikes of frozen water
MONSOON|🌧️|Heavy refreshing seasonal Indian rains
CYCLONE|🌀|Powerful swirling tropical windstorm
TORNADO|🌪️|Spinning funnel cloud crossing land
VOLCANO|🌋|Fiery mountain erupting hot lava
GLACIER|🧊|Slow-moving giant river of ancient ice
ICEBERG|🧊|Massive floating chunk of ocean ice
WATERFALL|🏞️|Rushing river plunging down a cliff
FOUNTAIN|⛲|Graceful spouting water park feature
HORIZON|🌅|Far line where sky meets earth or sea
MOUNTAIN|🏔️|Towering rocky peak rising high
HILLSIDE|⛰️|Sloping green side of a gentle hill
PASTURE|🐄|Grassy farm meadow where cows graze
SAVANNA|🦁|Warm grassy plain dotted with trees
BANYANS|🌳|Huge shady Indian trees with hanging roots
BAMBOOS|🎋|Tall fast-growing hollow green stalks
SUNFLOWER|🌻|Tall bright yellow flower facing the sun
MARIGOLD|🌼|Bright orange festive garland flower
JASMINE|🤍|Sweet fragrant small white star flower
HIBISCUS|🌺|Big bright trumpet-shaped tropical bloom
ORCHIDS|🪻|Delicate exotic colorful garden blooms
DAFFODIL|🌼|Cheerful yellow trumpet spring flower
LAVENDER|💜|Calming fragrant purple flower spikes
BLOSSOM|🌸|Fresh spring flower opening on trees
BRANCHES|🌿|Spreading wooden limbs on tall trees
SEEDLING|🌱|Tiny newly sprouted baby plant
HARVEST|🌾|Season of gathering ripe farm crops
SWEATER|🧶|Warm cozy knitted winter top
RAINCOAT|🧥|Waterproof jacket keeping rain off
UNIFORM|👔|Matching outfit worn at school
PAJAMAS|🛌|Soft comfy nighttime sleeping clothes
TROUSERS|👖|Neat full-length everyday pants
SLIPPERS|🩴|Soft cozy shoes worn indoors
SNEAKERS|👟|Comfy rubber-soled running shoes
NECKLACE|📿|Pretty chain worn around the neck
BRACELET|⌚|Decorative band worn on the wrist
EARRING|💎|Small sparkling jewel worn on ears
UMBRELLA|☂️|Folding canopy keeping you dry in rain
SUITCASE|🧳|Boxy travel bag packed for trips
HANDBAG|👜|Carried everyday purse with straps
PADLOCK|🔒|Strong metal lock opened with a key
KEYRING|🔑|Small metal ring holding house keys
PERFUME|🧴|Sweet fragrant liquid spray
SHAMPOO|🧴|Foamy wash cleaning your hair
TOOTHBRUSH|🪥|Bristled daily cleaner for pearly teeth
TOOTHPASTE|🪥|Minty cream squeezed for brushing teeth
BANDAGE|🩹|Soft sticky strip covering small scrapes
VITAMIN|🍊|Healthy nutrient keeping bodies strong
MEDICINE|💊|Doctor-prescribed remedy helping recovery
HOSPITAL|🏥|Caring building where doctors heal people
PHARMACY|💊|Shop where medicines are picked up
STADIUM|🏟️|Huge open arena for big matches
PLAYGROUND|🛝|Sunny park filled with swings and slides
SWIMMING|🏊|Moving joyfully through cool pool water
FOOTBALL|⚽|Popular team ball sport on grass
BASEBALL|⚾|Bat-and-ball diamond field game
VOLLEYBALL|🏐|Team sport tapping a ball over high net
BASKETBALL|🏀|Fast court game shooting into high hoops
BADMINTON|🏸|Racket game hitting a feathered shuttle
ARCHERY|🏹|Target sport shooting arrows with a bow
BOWLING|🎳|Rolling a heavy ball to topple ten pins
SKATING|⛸️|Gliding smoothly on blades or wheels
SKIPPING|🪢|Jumping playfully over a turning rope
CAMPING|⛺|Sleeping outdoors in tents under stars
FISHING|🎣|Patiently catching fish with a rod
TREKKING|🥾|Long exciting walk up mountain trails
GARDENING|🪴|Planting and watering flowers and veggies
COOKING|🍳|Preparing warm tasty meals in kitchen
READING|📖|Enjoying stories and facts in books
WRITING|✍️|Putting clear thoughts down in words
SINGING|🎤|Making cheerful tunes with your voice
DANCING|💃|Moving happily in time with music
LAUGHING|😂|Giggling joyfully at funny moments
SMILING|😊|Showing bright warm happiness on face
HELPING|🤝|Lending a kind hand to someone
SHARING|🎁|Giving part of what you have kindly
LEARNING|🧠|Discovering exciting new ideas daily
PLAYING|🎮|Having fun with games and friends
RUNNING|🏃|Moving fast on both feet
JUMPING|🦘|Leaping joyfully up into the air
CLIMBING|🧗|Moving steadily upward with effort
MORNING|🌅|Fresh early part of the day
EVENING|🌆|Calm cooling hours before night
MIDNIGHT|🌙|Twelve o'clock right in middle of night
YESTERDAY|⏪|The day right before today
TOMORROW|⏩|The brand new day coming next
WEEKEND|🎉|Fun Saturday and Sunday break
TUESDAY|📅|Second weekday after Monday
THURSDAY|📅|Weekday right before Friday
SATURDAY|🎈|First relaxing weekend day
JANUARY|❄️|First month starting a brand new year
FEBRUARY|💌|Shortest second month of the year
OCTOBER|🎃|Tenth autumn month of cool breezes
NOVEMBER|🍂|Eleventh month of crisp days
DECEMBER|🎄|Twelfth festive winter closing month
CENTURY|🏛️|Span of one hundred full years
HUNDRED|💯|Ten tens counted all together
THOUSAND|🔢|Ten hundreds counted together
MILLION|🌟|One thousand thousands combined
QUARTER|🥧|One equal part out of four
DIAMOND|💎|Sparkling four-pointed precious gem
TRIANGLE|🔺|Shape having three straight sides
RECTANGLE|▭|Four-sided box with two longer sides
PENTAGON|⬟|Flat shape with five straight sides
HEXAGON|⬢|Honeycomb shape with six equal sides
OCTAGON|🛑|Stop-sign shape with eight sides
PYRAMID|🔺|Ancient pointed triangular monument
CYLINDER|🥫|Round tube shape like a tin can
PATTERN|🎨|Neat repeating arrangement of shapes
AMAZING|🤩|So wonderful it leaves you amazed
AWESOME|🌟|Really cool and impressive
BEAUTIFUL|🌺|Lovely and pleasing to look at
BRILLIANT|💡|Very bright, smart, and shining
CAREFUL|🛡️|Paying close attention to stay safe
CHEERFUL|😄|Always bright, happy, and smiling
COLORFUL|🌈|Filled with lots of lively hues
CREATIVE|🎨|Full of fresh original imagination
CURIOUS|🔍|Eager to ask questions and explore
DELICIOUS|😋|Super yummy and tasty to eat
DIFFERENT|🔄|Not the same as another thing
EXCITED|🤩|Bursting with happy anticipation
EXCELLENT|🏆|Top-notch and wonderfully done
FANTASTIC|✨|Extraordinarily great and fun
FAVORITE|❤️|Liked best above all others
FEARLESS|🦁|Bold and brave without fear
FRIENDLY|🤝|Warm, welcoming, and easy to talk to
GENEROUS|🎁|Happy to give and share freely
GRATEFUL|🙏|Feeling truly thankful inside
HANDSOME|😊|Looking neat, smart, and pleasant
HARMLESS|🕊️|Safe and unable to hurt anyone
HEALTHY|🥗|Strong, active, and full of wellness
HELPFUL|🙌|Always ready to lend a hand
HONESTLY|🤝|Speaking truly and sincerely
HOPEFUL|🌅|Looking forward with bright optimism
IMPORTANT|⭐|Matters a great deal
JOYFULLY|🎉|With happy sparkling cheer
KINDNESS|❤️|Gentle caring way of treating others
MARVELOUS|✨|Truly wonderful and astonishing
NATURAL|🌿|Made by earth rather than factories
ORDINARY|📘|Everyday, usual, and familiar
PATIENT|⏳|Waiting calmly without getting upset
PEACEFUL|🕊️|Quiet, calm, and free of noise
PERFECT|💯|Complete without a single flaw
PLAYFUL|🐶|Lively and always ready for fun
PLEASANT|🌸|Nice, enjoyable, and agreeable
POPULAR|🌟|Well-liked by lots of people
POWERFUL|⚡|Having tremendous strength
PRECIOUS|💎|Deeply loved and very valuable
PROMISE|🤝|Solemn word you always keep
PROTECT|🛡️|Keep someone safe from harm
QUALITY|⭐|How well something is made
QUICKLY|⚡|At a brisk speedy pace
QUIETLY|🤫|Softly without making loud noise
REGULAR|📅|Happening on a steady routine
RESPECT|🙏|Polite admiration for others
SERIOUS|🧐|Thoughtful and focused on truth
SHINING|✨|Glowing brightly in the light
SILENCE|🤫|Complete peaceful absence of noise
SIMPLER|✨|Easier and clearer to follow
SINCERE|❤️|Genuine and true from the heart
SKILLED|🛠️|Trained well to do great work
SPECIAL|🌟|Uniquely treasured and rare
SPLENDID|👑|Magnificent and super impressive
STRANGE|🔮|Unusual and surprising to see
SUCCESS|🏆|Reaching a goal you worked hard for
SUPPORT|🤝|Stand by and encourage someone
SURPRISE|🎁|Unexpected happy twist or gift
SWEETLY|🍯|In a gentle sugary charming way
TALENTED|🎭|Gifted with impressive natural skill
THANKFUL|🙏|Filled with warm gratitude
THOUGHT|💭|Idea forming inside your mind
TOGETHER|🤝|Side by side as one group
TREASURE|💰|Hidden chest of shiny gold and jewels
TRIUMPH|🏆|Big proud victory after effort
TROUBLE|⚠️|Tricky problem needing a fix
TRUTHFUL|✅|Always honest in every word
UNUSUAL|🦄|Rare and not seen every day
USELESS|🗑️|Not helpful for the job
VALUABLE|💎|Worth a lot and treasured
VICTORY|🥇|Winning a hard-fought game
VILLAGE|🏡|Small peaceful countryside town
WELCOME|👋|Warm happy greeting on arrival
WHISPER|🤫|Speak very softly near an ear
WILLING|👍|Ready and happy to help out
WONDERS|🌟|Amazing sights that inspire awe
WORKSHOP|🛠️|Hands-on room for crafting and building
WRESTLE|🤼|Grappling sport testing strength
WRINKLE|👕|Small folded crease in cloth
YOUNGER|🧒|Having fewer years of age
ADVENTURE|🗺️|Exciting journey full of discoveries
AFTERNOON|☀️|Sunny time between noon and evening
AGREEMENT|🤝|Friendly deal everyone accepts
ALPHABET|🔤|Complete set of letters A to Z
APPLAUSE|👏|Happy clapping cheering a show
AQUARIUM|🐠|Glass water home for colorful fish
ARCHITECT|🏛️|Designer who plans smart buildings
ATTENTION|👀|Focused listening and careful watch
AUDIENCE|🎭|Crowd watching a concert or play
AUTOMATIC|⚙️|Working smoothly all by itself
BALLOONS|🎈|Colorful floating party decorations
BANDAGES|🩹|Protective strips for tiny cuts
BASEMENT|🏠|Room built below the ground floor
BEACHBALL|🏖️|Light striped inflatable seaside toy
BEGINNER|🌱|Someone just starting to learn
BELONGING|🏠|Warm feeling of fitting right in
BIOGRAPHY|📖|True life story of a real person
BOOKMARK|🔖|Pretty strip saving your page spot
BOOKSTORE|📚|Cozy shop selling brand new books
BOOMERANG|🪃|Curved thrown stick flying back around
BOUNDARY|🚧|Marked outer edge of a field
BREAKFAST|🥞|Healthy first meal of the morning
BREATHING|🌬️|Steady flow of air in and out
BRIEFCASE|💼|Neat flat bag carrying office papers
BRIGHTEST|☀️|Shining more strongly than all others
BROADCAST|📡|TV or radio show sent to many homes
BROCHURE|📄|Folded leaflet sharing helpful info
BUILDING|🏢|Tall structure with walls and roof
BULLDOZER|🚜|Heavy yellow machine pushing earth
CAFETERIA|🍽️|School dining hall serving lunch
CALCULATE|🧮|Work out math answers carefully
CARDIGAN|🧶|Cozy front-buttoned knit sweater
CARPENTRY|🪚|Skill of making neat wooden objects
CARTOONS|📺|Fun animated drawings moving on screen
CASSEROLE|🍲|Warm oven-baked family dish
CELEBRATE|🎉|Rejoice happily on a special day
CHALLENGE|🎯|Fun tricky test helping you grow
CHAMPION|🏆|Top winner of a big tournament
CHARACTER|🎭|Person or animal in a storybook
CHECKLIST|✅|Handy list of tasks to tick off
CHILDHOOD|🧸|Happy growing years of being a kid
CLEANING|🧹|Tidying up dust and clutter neatly
CLOTHING|👕|Shirts, pants, and outfits we wear
CLUBHOUSE|🏡|Fun secret meeting spot for friends
COASTLINE|🏖️|Edge where land meets the ocean
COCKATOO|🦜|Crested white talking parrot
COLLECTION|📦|Curated group of treasured items
COMMUNITY|🏘️|Friendly neighbors living together
COMPANION|🐶|Loyal friend always at your side
COMPASSION|❤️|Deep kindness toward anyone hurting
COMPLAINT|💬|Voicing concern when something feels wrong
COMPLETE|✅|Finished fully with nothing missing
CONCERNED|🤔|Caring and slightly worried
CONCLUDE|🏁|Wrap up and reach a final answer
CONDITION|📋|State or shape something is in
CONFIDENT|💪|Believing calmly in your own ability
CONFUSION|❓|Mixed-up feeling before things clear
CONSTRUCT|🏗️|Build carefully piece by piece
CONTAINER|📦|Box, jar, or bin holding items
CONTINENT|🌍|One of Earth's seven huge landmasses
COOPERATE|🤝|Work smoothly together as a team
COPYRIGHT|©️|Legal rule protecting original work
COURTYARD|🏡|Open sunny patio enclosed by walls
CRAFTWORK|🎨|Handmade creative artistic project
CREATION|✨|Something imaginative brought to life
CREATURE|🐾|Any living animal big or small
CROSSROAD|🚦|Place where two busy roads meet
CROSSWORD|🧩|Interlocking letter clue grid game
CUCUMBERS|🥒|Cool crisp green garden veggies
CUPBOARDS|🗄️|Closed shelves storing kitchenware
CURIOSITY|🔍|Eager urge to learn how things work
CUSTOMERS|🛒|Shoppers buying goods at a store
DAUGHTERS|👧|Girl children in a family
DAYDREAM|☁️|Happy imaginative thoughts while awake
DECORATE|🎀|Make a room look festive and pretty
DELIVERY|🚚|Bringing a package right to your door
DEPARTURE|✈️|Moment a train or plane sets off
DESCRIBE|🗣️|Explain clearly how something looks
DESIGNER|🎨|Creative planner of clothes or apps
DETERMINE|🎯|Decide firmly or find out for sure
DEVELOPER|💻|Builder who codes apps and websites
DICTIONARY|📖|Big reference book explaining word meanings
DIFFERENCE|➖|How two things are not alike
DIFFICULT|🧩|Challenging and needing extra thought
DIGESTION|🍎|How your body turns food into energy
DIRECTION|🧭|Way to go like north, south, east, west
DISAPPEAR|🪄|Vanish completely out of sight
DISCOVER|🔭|Find something exciting for the first time
DISCUSS|💬|Talk over ideas together politely
DISTANCE|📏|How far apart two places are
DOCUMENT|📄|Official written or printed paper
DOMINOES|🫙|Dotted tiles lined up to topple
DOORSTEP|🏠|Flat step right outside a front door
DOWNSTAIRS|🪜|On the lower floor of a house
DRIVEWAY|🚗|Short private lane leading to a garage
EARPHONES|🎧|Tiny audio buds fitting in your ears
EARTHQUAKE|🌍|Sudden shaking of the ground below
EDUCATION|🎓|Journey of learning at school and home
EFFECTIVE|✅|Working well to get great results
ELECTRIC|⚡|Powered by flowing electrical energy
ELEVATOR|🛗|Moving cabin lifting people between floors
EMERGENCY|🚨|Sudden urgent situation needing quick help
ENCOURAGE|📣|Cheer someone on to keep trying
ENERGETIC|⚡|Full of lively pep and vigor
ENJOYMENT|😄|Pure pleasure and fun from an activity
ENORMOUS|🐘|Huge and gigantic in size
ENVELOPE|✉️|Folded paper sleeve holding a letter
EQUIPMENT|🛠️|Special gear needed for a sport or job
ESSENTIAL|⭐|Truly needed and super important
EVERYBODY|👥|Every single person in the group
EVERYTHING|🌟|All things taken together
EVERYWHERE|🌍|In every single place around
EVOLUTION|🧬|Gradual change over very long ages
EXCELLENCE|🏆|Outstanding high standard of work
EXCHANGE|🔄|Give one item and receive another
EXCITEMENT|🎉|Happy buzzing energy about something fun
''';
