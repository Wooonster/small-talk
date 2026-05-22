import Foundation

struct TrendingStore {
    static let shared = TrendingStore()

    let all: [TrendingTopic] = seedTopics

    func recent(limit: Int) -> [TrendingTopic] {
        Array(all.sorted { $0.publishedDate > $1.publishedDate }.prefix(limit))
    }

    func topics(tagged tag: String) -> [TrendingTopic] {
        all.filter { $0.tags.contains(tag) }
    }
}

// MARK: - Seed Data

private let seedTopics: [TrendingTopic] = {
    let cal = Calendar.current
    let now = Date()

    func daysAgo(_ n: Int) -> Date {
        cal.date(byAdding: .day, value: -n, to: now) ?? now
    }

    func make(_ id: String, _ headline: String, _ teaser: String, _ tags: [String], _ sourceLabel: String, _ age: Int, _ opener: String) -> TrendingTopic {
        TrendingTopic(id: id, headline: headline, teaser: teaser, tags: tags, sourceLabel: sourceLabel, publishedDate: daysAgo(age), suggestedOpener: opener)
    }

    return [
        make("x-lol-fanfest-2026", "League of Legends fan fest chatter", "X trends are full of day-one clips, cosplay notes, and watch-party reactions.", ["Gaming", "Culture"], "X · trends24", 0, "Do esports events feel more like sports now, or still like fandom culture?"),
        make("x-colbert-late-night", "Late-night monologues are back in the group chat", "Colbert and late-night TV names were high on the X trend list.", ["Culture", "Entertainment"], "X · trends24", 0, "Do you still watch late-night clips, or only see the best bits online?"),
        make("x-kyle-busch-nascar", "NASCAR driver talk is everywhere", "Kyle Busch, Rowdy, Dale Earnhardt, and Watkins Glen were all moving through X trends.", ["Sports", "Culture"], "X · trends24", 0, "Are motorsports fun because of the race, the personalities, or the nostalgia?"),
        make("x-josh-hart-knicks", "NBA playoff player discourse", "Josh Hart, Mikal Bridges, Brunson, and Knicks tags kept appearing in X's US trends.", ["Sports"], "X · trends24", 0, "Are playoff fans harder on role players or stars?"),
        make("x-the-cure", "The Cure trend revival", "Music nostalgia and fan reactions pushed The Cure into the current X trend timeline.", ["Music", "Culture"], "X · trends24", 0, "What older band still feels surprisingly current to you?"),
        make("x-nathan-lane", "Nathan Lane appreciation wave", "A theater and screen favorite resurfaced in social conversation.", ["Entertainment", "Culture"], "X · trends24", 0, "Which actor can make you trust a show just by being in it?"),
        make("x-critical-role-spoilers", "Spoiler etiquette for fandoms", "Critical Role spoiler tags trended as viewers reacted in real time.", ["Gaming", "Entertainment"], "X · trends24", 0, "Do spoiler rules make fandom better, or do they make everyone tense?"),
        make("x-destiny-game", "Destiny players are debating the next move", "Destiny and Bungie both landed in the US X trend stream.", ["Gaming", "Tech"], "X · trends24", 0, "What keeps people loyal to a game even when they're constantly arguing about it?"),
        make("x-olivia-rodrigo", "Olivia Rodrigo fandom check-in", "Pop fandom reactions pushed Olivia Rodrigo into the day's X trends.", ["Music", "Culture"], "X · trends24", 0, "What artist feels like they own a very specific mood?"),
        make("x-paul-mccartney", "Paul McCartney nostalgia moment", "A classic music name resurfaced alongside other entertainment trends.", ["Music", "Culture"], "X · trends24", 0, "Do legacy artists hit differently live, or is the recording the real magic?"),
        make("x-marathon-bungie", "Marathon and Bungie debate", "Gaming timelines are weighing what players expect from Bungie's Marathon.", ["Gaming", "Tech"], "X · trends24", 0, "How much patience do you have for a game that needs time to find itself?"),
        make("x-warframe", "Warframe community buzz", "Warframe reappeared in X trends as long-running game communities compared notes.", ["Gaming"], "X · trends24", 0, "What makes a long-running game feel welcoming instead of impossible to enter?"),
        make("x-sol-crypto", "Crypto ticker small talk", "$SOL appeared in the trend list, keeping crypto price chatter alive.", ["Tech", "Money"], "X · trends24", 0, "Do crypto conversations feel more like tech talk or market gossip now?"),
        make("x-daylight-time", "Standard time versus daylight time", "Time-change language popped up again in US X trends.", ["Lifestyle"], "X · trends24", 0, "Would you rather keep brighter evenings or easier mornings all year?"),
        make("x-sepsis-awareness", "Health awareness in the trend list", "Sepsis surfaced as a public-health keyword among entertainment and sports trends.", ["Health", "Culture"], "X · trends24", 0, "Do health awareness posts online ever change what you remember to watch for?"),
        make("x-hooters-brand", "Restaurant brand nostalgia", "Hooters trending sparked a familiar mix of business, nostalgia, and pop-culture takes.", ["Food", "Culture"], "X · trends24", 0, "Which restaurant brand feels most tied to a specific era?"),
        make("x-chevron-energy", "Energy companies in everyday headlines", "Chevron appeared in X trends, giving people another opening into gas, prices, and climate talk.", ["Money", "Climate"], "X · trends24", 0, "Do you avoid energy-price conversations, or are they unavoidable now?"),
        make("x-plane-travel", "Air travel anxiety and plane stories", "Plane appeared in the US trend list, which always turns into travel-story fuel.", ["Travel", "Lifestyle"], "X · trends24", 0, "Are you calm on flights, or do you need a whole routine to get through them?"),
        make("x-letterman-colbert", "Late-night lineage talk", "Letterman and Colbert appearing together revived old-versus-new late-night comparisons.", ["Entertainment"], "X · trends24", 0, "Who was the late-night host people quoted most when you were growing up?"),
        make("x-pumas-football", "Pumas and global football chatter", "International football names kept mixing into the US trend stack.", ["Sports", "Culture"], "X · trends24", 0, "Do you follow teams, players, or just big matches when football gets loud online?"),
        make("reddit-nba-playoffs", "NBA playoff daily arguments", "Team subs and playoff threads kept daily discussion active across Reddit.", ["Sports", "Reddit"], "Reddit · r/nba", 1, "What makes playoff discourse fun instead of exhausting?"),
        make("reddit-timberwolves-thread", "Timberwolves fans process the week", "A May 20 daily thread kept fans trading playoff takes and player frustrations.", ["Sports", "Reddit"], "Reddit · r/timberwolves", 2, "Do local team threads feel like therapy during the playoffs?"),
        make("reddit-nuggets-thread", "Nuggets playoff watch party energy", "Reddit's Nuggets community hosted another playoff discussion thread this week.", ["Sports", "Reddit"], "Reddit · r/denvernuggets", 2, "Would you rather watch a tense game alone or in a loud fan thread?"),
        make("reddit-celtics-thread", "Celtics fans compare injuries and expectations", "A May 20 Celtics daily thread mixed roster talk with playoff anxiety.", ["Sports", "Reddit"], "Reddit · r/bostonceltics", 2, "Do fan communities get more realistic or more dramatic after injuries?"),
        make("reddit-games-moderation", "Game communities talk moderation", "A fresh r/Games state-of-the-subreddit thread put community rules back in focus.", ["Gaming", "Reddit"], "Reddit · r/Games", 1, "What kind of rules make an online community better without making it boring?"),
        make("reddit-wallstreet-nightly", "Retail investors keep the nightly thread alive", "Market-watch communities are still using daily threads to trade reactions in real time.", ["Money", "Reddit"], "Reddit · r/thewallstreet", 1, "Would you trust a finance take more from a friend, an analyst, or a comment thread?"),
        make("reddit-rddt-stock", "Reddit talks about Reddit stock", "The RDDT discussion thread kept the platform's own stock in the conversation.", ["Money", "Tech", "Reddit"], "Reddit · r/redditstock", 2, "Is it weird when a community becomes a company people trade?"),
        make("reddit-ai-llm-moderation", "AI discussion fatigue in programming spaces", "Developer communities are still negotiating how much AI and LLM content belongs there.", ["Tech", "Reddit"], "Reddit · r/programming", 2, "Are people tired of AI talk, or just tired of low-effort AI talk?"),
        make("reddit-ai-search-content", "AI answers and Reddit content", "Recent research and discussion kept circling how AI search changes visits back to Reddit.", ["Tech", "Culture", "Reddit"], "Reddit · AI search", 2, "Do you care where an AI answer got its source if the answer is useful?"),
        make("reddit-digg-reboot", "Digg nostalgia meets the AI-era web", "Search results around social platforms surfaced Digg's 2026 reboot and community-building pitch.", ["Tech", "Culture"], "Reddit/Web", 2, "Could an old social app come back if it promised calmer communities?"),
        make("xhs-618-outdoor", "618 outdoor gear planning", "Xiaohongshu 618 reports point to outdoor gear, destinations, and practical buying guides as high-interest areas.", ["Lifestyle", "Shopping"], "XHS · 618 report", 1, "Are you more likely to buy outdoor gear for a real plan or an imagined future trip?"),
        make("xhs-sunscreen-jackets", "Sunscreen clothing gets stylish", "Reports highlight sun-protective clothing shifting from pure function to outfit-driven content.", ["Fashion", "Wellness"], "XHS · 618 report", 1, "Would you wear sun-protective clothing if it looked like regular clothes?"),
        make("xhs-water-sports", "Water activities start peaking in May", "May water-play demand appears in Xiaohongshu's outdoor category calendar.", ["Travel", "Lifestyle"], "XHS · 618 report", 1, "Are water activities relaxing to you, or mostly logistics?"),
        make("xhs-yoga-wear", "Yoga wear as everyday clothing", "Yoga pants, sets, dopamine colors, and balletcore styling are appearing in shopping trend reports.", ["Fashion", "Wellness"], "XHS · 618 report", 1, "Do you think activewear became everyday wear because it's practical or because it signals a lifestyle?"),
        make("xhs-hyrox", "Hyrox curiosity grows", "Xiaohongshu sport reports describe Hyrox search interest moving from discovery to training and gear choices.", ["Sports", "Wellness"], "XHS · 618 report", 1, "Would you ever sign up for a fitness event just to have a training goal?"),
        make("xhs-trail-running", "Trail running stays niche but intense", "Outdoor trend notes keep pointing to races, elite runners, and gear as trail-running hooks.", ["Sports", "Travel"], "XHS · 618 report", 1, "Does trail running sound peaceful, punishing, or both?"),
        make("xhs-pickleball", "Pickleball awareness keeps spreading", "Ball-sport reports describe pickleball as a category still building recognition.", ["Sports", "Lifestyle"], "XHS · 618 report", 1, "What sport feels easiest to join as an adult beginner?"),
        make("xhs-beach-outfits", "Beach travel outfits are driving searches", "Xiaohongshu fashion reports point to beach and travel scenes lifting dress and sun-care demand.", ["Fashion", "Travel"], "XHS · 618 report", 1, "Do you pack outfits around the destination, or just bring what is comfortable?"),
        make("xhs-summer-menswear", "Men's summer outfits get scene-specific", "Menswear trend notes say users are searching by occasion, not just item type.", ["Fashion", "Lifestyle"], "XHS · 618 report", 1, "Is it easier to dress well when you think about the occasion first?"),
        make("xhs-summer-walks", "Walking and light outings as style prompts", "Search trends around walks, travel, and seasonal outings continue to shape outfit content.", ["Lifestyle", "Fashion"], "XHS · 618 report", 1, "What's your ideal outfit for a long city walk?"),
        make("xhs-camping-gear", "Camping gear advice stays useful", "Outdoor reports point to equipment selection and practical education as strong camping content.", ["Travel", "Shopping"], "XHS · 618 report", 1, "Are you a minimalist camper or a prepared-for-everything camper?"),
        make("xhs-stream-crossing", "Creek hiking and water shoes", "Reports highlight creek hiking and water-shoe guidance as outdoor subtopics with newcomer interest.", ["Travel", "Shopping"], "XHS · 618 report", 1, "What's one piece of gear that suddenly makes an outdoor plan feel possible?"),
        make("xhs-breathable-fabrics", "Cooling fabrics become a summer obsession", "Silk, cotton, quick-dry, and breathable materials are showing up as summer decision points.", ["Fashion", "Wellness"], "XHS · 618 report", 1, "Do you buy summer clothes for the look first or the fabric first?"),
        make("xhs-shopping-with-coupons", "618 coupon math enters the chat", "Shopping reports describe pre-seeding, mixed coupons, and timing as part of the seasonal buying ritual.", ["Shopping", "Money"], "XHS · 618 report", 1, "Do big sale events make shopping smarter or more complicated?"),
        make("xhs-maternity-food", "Family food planning before big sales", "Maternal and baby food reports frame 618 as an early planning window.", ["Family", "Shopping"], "XHS · 618 report", 2, "Do household purchases feel easier when you plan them in batches?"),
        make("xhs-rational-beauty", "Rational beauty replaces perfect beauty", "Recent Xiaohongshu observation pieces describe a move from expensive polish to practical, believable routines.", ["Beauty", "Lifestyle"], "XHS · lifestyle", 2, "Do you trust beauty advice more when it sounds practical instead of aspirational?"),
        make("xhs-summer-commute", "Commuting in heat becomes a style problem", "Sun protection, breathable clothing, and office-ready outfits combine into an early-summer topic.", ["Fashion", "Work"], "XHS · inferred", 2, "What's the hardest part of dressing for a hot commute and a cold office?"),
        make("xhs-micro-vacations", "Micro-vacations and nearby escapes", "Travel and shopping trends both point toward short, scene-specific outings rather than huge trips.", ["Travel", "Lifestyle"], "XHS · inferred", 2, "Would you rather take one big trip or several tiny escapes?"),
        make("xhs-outfit-ootd", "OOTD keeps turning products into scenes", "Fashion reports emphasize outfit posts as the way people evaluate items for real-life occasions.", ["Fashion", "Culture"], "XHS · 618 report", 2, "Do outfit posts help you imagine using something, or do they just make everything look better?"),
        make("xhs-male-self-shopping", "Men's self-shopping gets more identity-driven", "Menswear reports separate gifting behavior from self-purchase driven by work image and subculture fit.", ["Fashion", "Work"], "XHS · 618 report", 2, "Do you buy clothes to fit a role, a mood, or a community?"),
        make("xhs-live-shopping", "Live shopping keeps its rhythm", "Xiaohongshu commerce reports describe daily livestreaming, appointment reminders, and repeat product storytelling.", ["Shopping", "Tech"], "XHS · 618 report", 2, "Would you ever buy something from a live shopping stream, or does that feel too intense?")
    ]
}()
