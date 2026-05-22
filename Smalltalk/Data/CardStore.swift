import Foundation

protocol CardStoreProtocol {
    var all: [TopicCard] { get }
    func card(id: String) -> TopicCard?
    func cards(for scene: SceneType) -> [TopicCard]
    func dailyCard(for date: Date) -> TopicCard
}

struct CardStore: CardStoreProtocol {
    static let shared = CardStore()

    var all: [TopicCard] { _cards }

    func card(id: String) -> TopicCard? {
        _cards.first(where: { $0.id == id })
    }

    func cards(for scene: SceneType) -> [TopicCard] {
        _cards.filter { $0.scene == scene }
    }

    func dailyCard(for date: Date) -> TopicCard {
        let calendar = Calendar.current
        let dayOfYear = calendar.ordinality(of: .day, in: .year, for: date) ?? 1
        let index = (dayOfYear - 1) % max(_cards.count, 1)
        return _cards[index]
    }

    private let _cards: [TopicCard] = CardStore.baseCards + CardStore.generatedCards

    private static let baseCards: [TopicCard] = [
        makeCard(
            id: "office-release",
            title: "How's the week treating you?",
            hookLine: "A hallway-safe opener that invites more than a yes or no.",
            scene: .office,
            dialogues: [
                .init(speaker: .you, text: "How's the week treating you so far?", translation: "这周过得怎么样？", intentLabel: "Open gently"),
                .init(speaker: .them, text: "Busy, but not too chaotic yet.", translation: "有点忙，但还没到混乱的程度。", intentLabel: "Give texture"),
                .init(speaker: .you, text: "That's a decent place to be. Anything surprisingly smooth?", translation: "那已经不错了。有哪件事意外地顺利吗？", intentLabel: "Keep them talking"),
                .init(speaker: .them, text: "Actually, yes. A launch got approved faster than I expected.", translation: "其实有，某个项目上线比我预想的快。", intentLabel: "Positive detail")
            ],
            rescuePrompts: [
                .init(id: "office-release-r1", situation: "If they only say 'busy'", suggestedReply: "Busy in a good way, or the spreadsheet kind of way?"),
                .init(id: "office-release-r2", situation: "If they answer quickly and stop", suggestedReply: "What's taking most of your energy today?")
            ],
            variants: toneSet(
                natural: ("How's the week treating you so far?", "Anything surprisingly smooth?"),
                humorous: ("Are you winning against your calendar this week?", "Any tiny victory we can count?"),
                polite: ("How has your week been going so far?", "Has anything gone more smoothly than expected?"),
                breezy: ("How's your week looking?", "Anything feeling lighter than expected?")
            )
        ),
        makeCard(
            id: "office-coffee",
            title: "Is this your first coffee or your rescue coffee?",
            hookLine: "A playful desk-to-kitchen opener that feels human, not corporate.",
            scene: .office,
            dialogues: [
                .init(speaker: .you, text: "Is this your first coffee or your rescue coffee?", translation: "这是今天第一杯，还是救命咖啡？", intentLabel: "Light joke"),
                .init(speaker: .them, text: "Definitely rescue coffee.", translation: "绝对是救命咖啡。", intentLabel: "Match the energy"),
                .init(speaker: .you, text: "Okay, so it's that kind of morning. What happened?", translation: "看来今天早上不太平。发生什么了？", intentLabel: "Invite a story"),
                .init(speaker: .them, text: "Too many meetings before 10.", translation: "十点前会议太多了。", intentLabel: "Specific detail")
            ],
            rescuePrompts: [
                .init(id: "office-coffee-r1", situation: "If they laugh but don't add more", suggestedReply: "I feel that. Was it meetings, email, or just life?"),
                .init(id: "office-coffee-r2", situation: "If they say 'first coffee'", suggestedReply: "Nice, then the day still has potential.")
            ],
            variants: toneSet(
                natural: ("Is this your first coffee or your rescue coffee?", "What happened?"),
                humorous: ("Are we drinking coffee for flavor or survival today?", "What pushed it into survival mode?"),
                polite: ("Is this your first coffee of the day or more of a recovery one?", "What has made the morning so busy?"),
                breezy: ("First coffee, or emergency coffee?", "What kind of morning is it?")
            )
        ),
        makeCard(
            id: "cafe-order",
            title: "That looks like a good order.",
            hookLine: "A warm observation that works when the room is quiet and friendly.",
            scene: .cafe,
            dialogues: [
                .init(speaker: .you, text: "That looks like a good order. Have you had it before?", translation: "这看起来点得不错。你之前喝过吗？", intentLabel: "Use the environment"),
                .init(speaker: .them, text: "Yeah, it's my usual here.", translation: "有，这是我在这儿的固定点单。", intentLabel: "Offer a foothold"),
                .init(speaker: .you, text: "Then I trust the recommendation. What's good about it?", translation: "那我相信这个推荐。它最好的地方是什么？", intentLabel: "Invite opinion"),
                .init(speaker: .them, text: "It's strong without being too bitter.", translation: "味道够重，但不会太苦。", intentLabel: "Share detail")
            ],
            rescuePrompts: [
                .init(id: "cafe-order-r1", situation: "If they just say 'yeah'", suggestedReply: "Would you order it again, or are you still exploring the menu?"),
                .init(id: "cafe-order-r2", situation: "If you want to sound lighter", suggestedReply: "Good to know. I might copy your homework.")
            ],
            variants: toneSet(
                natural: ("That looks like a good order. Have you had it before?", "What's good about it?"),
                humorous: ("That drink looks like it knows what it's doing.", "Is it worth me shamelessly copying you?"),
                polite: ("That looks like a good choice. Have you tried it before?", "What do you like most about it?"),
                breezy: ("That looks good. Is it a regular order for you?", "What makes it worth repeating?")
            )
        ),
        makeCard(
            id: "cafe-book",
            title: "Is the book worth committing to?",
            hookLine: "Useful when you want to connect through what they're already doing.",
            scene: .cafe,
            dialogues: [
                .init(speaker: .you, text: "Is the book worth committing to, or are you still deciding?", translation: "这本书值得读下去吗，还是你还在观望？", intentLabel: "Ask with humor"),
                .init(speaker: .them, text: "I'm leaning toward yes. It starts slowly, though.", translation: "我倾向于值得，不过开头有点慢。", intentLabel: "Balanced answer"),
                .init(speaker: .you, text: "That's honest. What kept you going?", translation: "这回答很真诚。是什么让你继续读下去的？", intentLabel: "Invite reflection"),
                .init(speaker: .them, text: "The writing is really sharp once it gets moving.", translation: "一旦进入状态，文笔真的很厉害。", intentLabel: "Meaningful detail")
            ],
            rescuePrompts: [
                .init(id: "cafe-book-r1", situation: "If they just smile", suggestedReply: "I always want a quick review before I commit to a long book."),
                .init(id: "cafe-book-r2", situation: "If they say 'still deciding'", suggestedReply: "That's fair. What usually makes you stick with a book?")
            ],
            variants: toneSet(
                natural: ("Is the book worth committing to, or are you still deciding?", "What kept you going?"),
                humorous: ("Should I trust that book, or is it wasting your time?", "What saved it from the abandon pile?"),
                polite: ("Is the book turning out to be a good one, or are you still deciding?", "What made it interesting enough to continue?"),
                breezy: ("Is that book earning its spot today?", "What made you keep reading?")
            )
        ),
        makeCard(
            id: "party-host",
            title: "How do you know the host?",
            hookLine: "Classic for a reason. It is easy, social, and naturally branches.",
            scene: .party,
            dialogues: [
                .init(speaker: .you, text: "How do you know the host?", translation: "你怎么认识主人的？", intentLabel: "Classic entry"),
                .init(speaker: .them, text: "We worked together a few years ago.", translation: "我们几年前一起工作过。", intentLabel: "Context"),
                .init(speaker: .you, text: "That explains the relaxed energy. Were you on the same team?", translation: "难怪你看起来挺放松的。你们以前是同一个团队吗？", intentLabel: "Follow the detail"),
                .init(speaker: .them, text: "Yeah, we survived the same project together.", translation: "对，我们一起熬过同一个项目。", intentLabel: "Shared history")
            ],
            rescuePrompts: [
                .init(id: "party-host-r1", situation: "If they answer in one line", suggestedReply: "Was it one of those jobs where people actually stayed friends?"),
                .init(id: "party-host-r2", situation: "If the room is loud", suggestedReply: "Host history is my favorite shortcut question at parties.")
            ],
            variants: toneSet(
                natural: ("How do you know the host?", "Were you on the same team?"),
                humorous: ("What's your route to the host tonight?", "Did you meet through fun, chaos, or work?"),
                polite: ("How do you know the host, if you don't mind me asking?", "Were you working together at the time?"),
                breezy: ("What's your connection to the host?", "How far back do you go?")
            )
        ),
        makeCard(
            id: "party-room",
            title: "This room has two energies.",
            hookLine: "Great for noticing the environment and sounding present, not rehearsed.",
            scene: .party,
            dialogues: [
                .init(speaker: .you, text: "This room has two energies: deep conversation and people hunting snacks.", translation: "这个房间就两种氛围：认真聊天和找零食的人。", intentLabel: "Observation"),
                .init(speaker: .them, text: "I'm definitely in the snacks category.", translation: "我绝对属于找零食那一类。", intentLabel: "Play along"),
                .init(speaker: .you, text: "Strong choice. Have you found the best part of the table yet?", translation: "很明智。你找到餐桌上最好吃的部分了吗？", intentLabel: "Keep it easy"),
                .init(speaker: .them, text: "The tiny desserts are carrying the whole event.", translation: "小甜点撑起了整个活动。", intentLabel: "Specific and fun")
            ],
            rescuePrompts: [
                .init(id: "party-room-r1", situation: "If they nod but stay quiet", suggestedReply: "I'm still collecting evidence. Any standout item so far?"),
                .init(id: "party-room-r2", situation: "If they pick deep conversation", suggestedReply: "Then I should probably ask one decent question.")
            ],
            variants: toneSet(
                natural: ("This room has two energies: deep conversation and people hunting snacks.", "Have you found the best part of the table yet?"),
                humorous: ("This party feels split between philosophers and snack scouts.", "Which team are you on?"),
                polite: ("This room seems to have two moods: conversation and snack exploration.", "Have you found anything especially good?"),
                breezy: ("This room has strong conversation energy and strong snack energy.", "Which one are you following?")
            )
        ),
        makeCard(
            id: "firstmeet-name",
            title: "That's a great name.",
            hookLine: "Works best when you follow quickly with a real question, not just a compliment.",
            scene: .firstMeet,
            dialogues: [
                .init(speaker: .you, text: "That's a great name. Do people usually get it right the first time?", translation: "这个名字很好听。别人第一次通常会念对吗？", intentLabel: "Compliment plus question"),
                .init(speaker: .them, text: "Honestly, not often.", translation: "说实话，不太会。", intentLabel: "Open door"),
                .init(speaker: .you, text: "Then I feel weirdly proud right now. Is there a story behind it?", translation: "那我现在有点莫名自豪了。这个名字有故事吗？", intentLabel: "Earn the follow-up"),
                .init(speaker: .them, text: "My grandmother chose it, actually.", translation: "其实是我奶奶起的。", intentLabel: "Personal detail")
            ],
            rescuePrompts: [
                .init(id: "firstmeet-name-r1", situation: "If they just say 'sometimes'", suggestedReply: "Then I'll count myself lucky today. Is there a meaning behind it?"),
                .init(id: "firstmeet-name-r2", situation: "If it feels too personal", suggestedReply: "You can tell me if it's a long story version or a short story version.")
            ],
            variants: toneSet(
                natural: ("That's a great name. Do people usually get it right the first time?", "Is there a story behind it?"),
                humorous: ("That's a strong name. Does it ever defeat people's pronunciation?", "Do you have a short version for confused strangers?"),
                polite: ("That's a lovely name. Do people usually pronounce it correctly?", "Is there a story behind it?"),
                breezy: ("Great name. Do people get it right on the first try?", "Is there a story there?")
            )
        ),
        makeCard(
            id: "firstmeet-local",
            title: "Are you from around here?",
            hookLine: "Basic, but still useful when you make the follow-up more specific.",
            scene: .firstMeet,
            dialogues: [
                .init(speaker: .you, text: "Are you from around here, or did this city recruit you from somewhere better?", translation: "你是本地人，还是这座城市把你从更好的地方招募来的？", intentLabel: "Add playfulness"),
                .init(speaker: .them, text: "I moved here two years ago.", translation: "我两年前搬来的。", intentLabel: "Offer timeline"),
                .init(speaker: .you, text: "Long enough to have opinions, then. What's grown on you?", translation: "那已经足够形成看法了。这里有什么是你后来慢慢喜欢上的？", intentLabel: "Avoid yes-no"),
                .init(speaker: .them, text: "The pace, actually. It felt slow at first.", translation: "其实是节奏感，一开始我觉得很慢。", intentLabel: "Thoughtful detail")
            ],
            rescuePrompts: [
                .init(id: "firstmeet-local-r1", situation: "If they say 'yes, local'", suggestedReply: "Then you probably know the city in a way visitors never do. What's underrated?"),
                .init(id: "firstmeet-local-r2", situation: "If they say 'just moved'", suggestedReply: "That's a good moment to still notice everything. What's felt surprisingly different?")
            ],
            variants: toneSet(
                natural: ("Are you from around here, or did you move here?", "What's grown on you?"),
                humorous: ("Are you from here, or did the city win you over eventually?", "What's the city's best argument so far?"),
                polite: ("Are you from this area, or did you move here recently?", "What have you grown to like about it?"),
                breezy: ("Are you local, or did you move here?", "What's ended up growing on you?")
            )
        ),
        makeCard(
            id: "dating-weekend",
            title: "What did your ideal weekend look like recently?",
            hookLine: "More vivid than asking 'what do you do for fun?' and less interview-like.",
            scene: .dating,
            dialogues: [
                .init(speaker: .you, text: "What did your ideal weekend actually look like recently?", translation: "你最近一次理想的周末，真实地是什么样？", intentLabel: "Paint a picture"),
                .init(speaker: .them, text: "Coffee, a walk, and no obligations.", translation: "咖啡、散步，以及没有安排。", intentLabel: "Give mood"),
                .init(speaker: .you, text: "That sounds calm in a very intentional way. Is that your normal style?", translation: "这听起来是很有意识的平静。你平时也是这种风格吗？", intentLabel: "Explore preference"),
                .init(speaker: .them, text: "Mostly, yes. I like plans with breathing room.", translation: "大部分时候是，我喜欢留出呼吸空间的安排。", intentLabel: "Reveal personality")
            ],
            rescuePrompts: [
                .init(id: "dating-weekend-r1", situation: "If they answer briefly", suggestedReply: "That already sounds better than most weekends. What makes it ideal for you?"),
                .init(id: "dating-weekend-r2", situation: "If you want to flirt a little", suggestedReply: "That sounds suspiciously well-designed.")
            ],
            variants: toneSet(
                natural: ("What did your ideal weekend actually look like recently?", "Is that your normal style?"),
                humorous: ("What does a genuinely successful weekend look like in your world?", "Is that your natural habitat?"),
                polite: ("What would an ideal weekend look like for you lately?", "Is that usually how you like to spend your time?"),
                breezy: ("What has a really good weekend looked like for you recently?", "Is that pretty true to your style?")
            )
        ),
        makeCard(
            id: "dating-food",
            title: "What's a tiny thing that improves your day?",
            hookLine: "Gentle, a little intimate, and easy to answer without oversharing.",
            scene: .dating,
            dialogues: [
                .init(speaker: .you, text: "What's a tiny thing that reliably improves your day?", translation: "有什么小事能稳定地让你一天变好一点？", intentLabel: "Small intimacy"),
                .init(speaker: .them, text: "Good bread, honestly.", translation: "说实话，好吃的面包。", intentLabel: "Unexpected detail"),
                .init(speaker: .you, text: "That is a very trustworthy answer. Sweet bread or serious bread?", translation: "这个回答很靠谱。你是偏甜面包，还是正经面包？", intentLabel: "Play and qualify"),
                .init(speaker: .them, text: "Serious bread. Something warm and crusty.", translation: "正经面包，要热的、有脆皮的。", intentLabel: "Specific preference")
            ],
            rescuePrompts: [
                .init(id: "dating-food-r1", situation: "If they laugh", suggestedReply: "I stand by the idea that tiny pleasures are the real personality test."),
                .init(id: "dating-food-r2", situation: "If they say 'coffee'", suggestedReply: "Solid answer. Are we talking ritual coffee or emergency coffee?")
            ],
            variants: toneSet(
                natural: ("What's a tiny thing that reliably improves your day?", "Sweet bread or serious bread?"),
                humorous: ("What's your most dependable small joy?", "This answer may reveal everything about you."),
                polite: ("What's one small thing that usually improves your day?", "Would you say that's more of a ritual for you?"),
                breezy: ("What's one tiny thing that makes the day better?", "That says a lot, honestly.")
            )
        ),
        makeCard(
            id: "travel-delay",
            title: "Delays build temporary communities.",
            hookLine: "Airports and stations get easier when the opener sounds observant and human.",
            scene: .travel,
            dialogues: [
                .init(speaker: .you, text: "Delays really do create temporary little communities, don't they?", translation: "延误真的会制造临时小社群，对吧？", intentLabel: "Shared moment"),
                .init(speaker: .them, text: "They do. Everyone becomes weirdly united.", translation: "确实，大家会莫名其妙团结起来。", intentLabel: "Agree and expand"),
                .init(speaker: .you, text: "Exactly. Are you headed somewhere good at least?", translation: "就是这种感觉。至少你是去一个不错的地方吧？", intentLabel: "Move toward story"),
                .init(speaker: .them, text: "Yeah, visiting friends for the weekend.", translation: "对，周末去看朋友。", intentLabel: "Give context")
            ],
            rescuePrompts: [
                .init(id: "travel-delay-r1", situation: "If they just nod", suggestedReply: "I always wonder who's handling it well and who's silently losing patience."),
                .init(id: "travel-delay-r2", situation: "If you want a warmer pivot", suggestedReply: "At least it gives people permission to talk for a minute.")
            ],
            variants: toneSet(
                natural: ("Delays really do create temporary little communities, don't they?", "Are you headed somewhere good at least?"),
                humorous: ("A delay is basically forced group bonding.", "Is the destination at least worth this character-building moment?"),
                polite: ("Delays really do create a strange sense of temporary community, don't they?", "Are you traveling somewhere nice, at least?"),
                breezy: ("Delays make people weirdly social for a minute.", "Is the trip at least a good one?")
            )
        ),
        makeCard(
            id: "travel-view",
            title: "Do you always pick the window?",
            hookLine: "A simple travel opener that works because the context is obvious and immediate.",
            scene: .travel,
            dialogues: [
                .init(speaker: .you, text: "Do you always pick the window, or was that a lucky upgrade today?", translation: "你总是选靠窗，还是今天运气好？", intentLabel: "Anchor to context"),
                .init(speaker: .them, text: "Always the window. I need something to look at.", translation: "总选靠窗，我需要有东西看。", intentLabel: "Personal habit"),
                .init(speaker: .you, text: "That makes sense. Are you a scenery person or just anti-small-space?", translation: "很合理。你是喜欢看风景，还是只是讨厌封闭空间？", intentLabel: "Playful choice"),
                .init(speaker: .them, text: "A little of both, honestly.", translation: "老实说，两者都有。", intentLabel: "Nuanced answer")
            ],
            rescuePrompts: [
                .init(id: "travel-view-r1", situation: "If they only say 'always'", suggestedReply: "That sounds like a strong policy. What made it a rule?"),
                .init(id: "travel-view-r2", situation: "If they say 'aisle'", suggestedReply: "Respect. That's the practical traveler answer.")
            ],
            variants: toneSet(
                natural: ("Do you always pick the window, or was that luck today?", "Are you a scenery person or just anti-small-space?"),
                humorous: ("Is the window seat a personality trait for you?", "What made it official?"),
                polite: ("Do you usually choose the window seat, or was that just how it worked out today?", "Do you prefer it for the view?"),
                breezy: ("Are you always team window?", "What's the appeal for you?")
            )
        )
    ]

    private static let generatedCards: [TopicCard] = {
        generatedTopicSeeds.flatMap { seed in
            seed.titles.enumerated().map { index, title in
                makeGeneratedCard(scene: seed.scene, title: title, index: index)
            }
        }
    }()

    private static let generatedTopicSeeds: [(scene: SceneType, titles: [String])] = [
        (.office, ["The meeting that ended early", "Desk plants as personality", "Lunch spots near work", "Calendar survival strategies", "A tool that saves time", "The best quiet corner", "Friday energy check", "The office playlist question", "A small workplace win", "Commute-to-desk rituals"]),
        (.cafe, ["Seasonal drink opinions", "The best table in the room", "Working from a cafe", "Pastry display decisions", "People-watching without being weird", "Decaf after noon", "Favorite neighborhood cafe", "The reusable cup habit", "Coffee order evolution", "Reading in public"]),
        (.party, ["The snack table review", "How people know the host", "The room's hidden theme", "Party playlist detective work", "Who brought the best dish", "The early-leaver confession", "Pet photos at parties", "Finding the quieter corner", "The outfit compliment pivot", "The post-party recovery plan"]),
        (.firstMeet, ["Name story", "How long have you been here", "What brought you to this room", "The easy hometown question", "Shared friend map", "First impression of the place", "Something you're looking forward to", "The low-stakes hobby question", "A recent good recommendation", "What kind of week is this"]),
        (.dating, ["The ideal ordinary weekend", "Small joys that always work", "A food you defend", "Best recent recommendation", "Walk or dinner energy", "The travel pace question", "A comfort show confession", "Morning person evidence", "A tiny green flag", "The plan-with-breathing-room test"]),
        (.travel, ["Window or aisle loyalty", "Delay solidarity", "Packing light or prepared", "Airport food opinions", "A place worth returning to", "The local transit test", "Souvenir rules", "Best view of the trip", "One-city slow travel", "The hotel breakfast rating"]),
        (.commute, ["The surprisingly calm train", "Elevator weather check", "Podcast queue choices", "Transit delays as bonding", "The seat strategy question", "Walking route upgrades", "Bike lane observations", "The morning crowd rhythm", "Rainy commute hacks", "End-of-day energy check"]),
        (.gym, ["Favorite warm-up ritual", "Playlist that carries the workout", "New class nerves", "The towel policy question", "Stretching as a personality", "Machine wait diplomacy", "Post-workout snack debate", "Trying a new routine", "Workout streaks", "Gym bag essentials"]),
        (.neighborhood, ["A new place opening nearby", "Package room small talk", "Best time for the park", "The local shortcut", "Building lobby encounters", "Farmers market finds", "Noise that everyone noticed", "A dog everyone knows", "Trash day confusion", "The underrated block"]),
        (.family, ["The recipe people request", "Old photo discoveries", "Who remembers the story differently", "A childhood snack comeback", "Family group chat energy", "The holiday plan question", "A tiny tradition", "The useful relative skill", "The table seating pattern", "What changed since last time"]),
        (.classroom, ["The assignment everyone is decoding", "Study spot rankings", "Professor catchphrases", "Group project alignment", "Coffee before lecture", "Exam survival rituals", "A concept finally clicking", "Notebook or laptop", "Class recommendations", "The deadline calendar"]),
        (.conference, ["Best session so far", "Badge design opinions", "The coffee line opener", "How did you pick this talk", "A useful hallway insight", "Swag table restraint", "First conference or regular", "The panel question you wanted to ask", "Post-event city plans", "One idea worth taking home"]),
        (.online, ["A post everyone is reacting to", "Group chat notification style", "Voice note or text", "The meme that landed", "A thread worth reading", "Digital detox attempts", "Profile photo updates", "The algorithm guessing wrong", "A useful online recommendation", "The comment section mood"]),
        (.gaming, ["One more round energy", "Patch notes reactions", "Favorite co-op role", "Controller or keyboard", "The lobby vibe check", "A boss fight memory", "Cosmetic choices", "Game backlog guilt", "Streamer clip everyone saw", "The comfort game"]),
        (.shopping, ["Trying a new brand", "Sale decision logic", "The fitting room verdict", "Gift shopping pressure", "Window-shopping as therapy", "The return policy question", "Impulse buy limits", "Color choice debate", "A practical splurge", "The checkout line opener"]),
        (.wellness, ["Sleep routine experiments", "Hydration reminders", "A walk that reset the day", "Stretching breaks", "Meal prep reality", "Screen-free mornings", "The sunscreen habit", "A low-effort reset", "Breathing room in the calendar", "Tiny habit tracking"]),
        (.sports, ["Game-day snack ranking", "Bandwagon honesty", "A player everyone is debating", "The jersey story", "Watching live versus highlights", "The overtime stress test", "Fantasy league diplomacy", "Pickleball curiosity", "Running event nerves", "The post-game mood"]),
        (.music, ["A song stuck on repeat", "Concert ticket decisions", "Old band rediscovery", "Playlist naming habits", "Festival outfit logistics", "The encore debate", "A surprisingly good cover", "Lyrics people mishear", "Music while working", "Album or singles listener"]),
        (.pets, ["The pet name story", "A tiny dramatic habit", "Treat preferences", "Best photo on your phone", "Pet-sitter instructions", "Morning routine negotiations", "The vet visit aftermath", "Toys that actually work", "A walk route favorite", "The pet personality read"]),
        (.weekend, ["Errand route planning", "Brunch or sleep-in", "A tiny home project", "Sunday reset rituals", "A local event maybe worth it", "The weather-based plan", "Trying one new place", "Laundry as adulthood", "Weekend screen limits", "Monday avoidance strategies"])
    ]

    private static func makeGeneratedCard(scene: SceneType, title: String, index: Int) -> TopicCard {
        let idTitle = title
            .lowercased()
            .replacingOccurrences(of: " ", with: "-")
            .replacingOccurrences(of: "'", with: "")
        let opener = "What's your take on \(title.lowercased())?"
        let followUp = "What made you notice that lately?"

        return makeCard(
            id: "\(scene.rawValue)-topic-\(index + 1)-\(idTitle)",
            title: title,
            hookLine: "A low-pressure way to turn \(scene.title.lowercased()) context into a real exchange.",
            scene: scene,
            dialogues: [
                .init(speaker: .you, text: opener, translation: nil, intentLabel: "Open gently"),
                .init(speaker: .them, text: "I actually have an opinion on that.", translation: nil, intentLabel: "Offer a foothold"),
                .init(speaker: .you, text: followUp, translation: nil, intentLabel: "Invite a story"),
                .init(speaker: .them, text: "It came up recently, and I realized I had a whole little system.", translation: nil, intentLabel: "Share detail")
            ],
            rescuePrompts: [
                .init(id: "\(scene.rawValue)-topic-\(index + 1)-r1", situation: "If they answer briefly", suggestedReply: "Fair. Is it something you care about, or just something you noticed?"),
                .init(id: "\(scene.rawValue)-topic-\(index + 1)-r2", situation: "If the topic feels too narrow", suggestedReply: "I might be overthinking it, but small habits are weirdly revealing.")
            ],
            variants: toneSet(
                natural: (opener, followUp),
                humorous: ("Do you have a strong opinion on \(title.lowercased()), or are you normal about it?", "What pushed you into having a take?"),
                polite: ("Can I ask your opinion on \(title.lowercased())?", "What has shaped how you think about it?"),
                breezy: ("Quick question: \(title.lowercased())?", "What's the story there?")
            )
        )
    }

    private static func makeCard(
        id: String,
        title: String,
        hookLine: String,
        scene: SceneType,
        dialogues: [DialogueTurn],
        rescuePrompts: [RescuePrompt],
        variants: [ToneVariant]
    ) -> TopicCard {
        TopicCard(
            id: id,
            title: title,
            hookLine: hookLine,
            scene: scene,
            toneVariants: variants,
            dialogues: dialogues,
            rescuePrompts: rescuePrompts,
            difficulty: .easy,
            languageMode: .bilingual
        )
    }

    private static func toneSet(
        natural: (String, String),
        humorous: (String, String),
        polite: (String, String),
        breezy: (String, String)
    ) -> [ToneVariant] {
        [
            ToneVariant(tone: .natural, opener: natural.0, followUp: natural.1),
            ToneVariant(tone: .humorous, opener: humorous.0, followUp: humorous.1),
            ToneVariant(tone: .polite, opener: polite.0, followUp: polite.1),
            ToneVariant(tone: .breezy, opener: breezy.0, followUp: breezy.1)
        ]
    }
}
