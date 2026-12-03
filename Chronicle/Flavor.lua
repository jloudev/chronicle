-- Chronicle: Flavor
-- The personal touches: class and race asides, running jokes (nemeses,
-- death streaks, milestones), late-night remarks, chapter epilogues and the
-- epithets the hero earns. All first person, all olde English.
--
-- Placeholders as in Narrator.lua, plus {n} (a count), {nth} ("third"),
-- {deaths} {levels} {loot} {zones} {groups}.
--
-- Want to add a joke? Add a line to any list. Lines are chosen per entry,
-- so the same moment always reads the same way.

local ADDON_NAME, ns = ...

local F = {}
ns.Flavor = F

---------------------------------------------------------------------------
-- Class asides (keys are the game's class tokens)
---------------------------------------------------------------------------

F.classLevel = {
    WARRIOR = {
        "I celebrated by hitting something. Then I hit it again, to be sure.",
        "My rage, for once, was entirely joyful.",
        "I shouted at the sky. The sky, wisely, did not answer back.",
        "I celebrated by challenging a nearby tree to a duel. I won, narrowly.",
    },
    MAGE = {
        "I conjured a celebratory loaf, and a little water to wash it down.",
        "I marked the day by turning a passing sheep into a slightly different sheep.",
        "I read three more books about it, to be certain it had truly happened.",
        "I celebrated with a small fireball, which set fire to rather more than I intended.",
    },
    ROGUE = {
        "I celebrated quietly, in the shadows, as is our way. Also I picked a pocket.",
        "None saw me celebrate. That is rather the point.",
        "I toasted myself in a dark corner, with a drink I had not, strictly, paid for.",
        "I bought myself a present. By bought, I mean took.",
    },
    HUNTER = {
        "My pet seemed prouder of it than I, and asked to be fed in honor of the occasion.",
        "I loosed one arrow skyward in triumph and lost it at once.",
        "I marked the occasion by buying more arrows than any sane person needeth.",
        "My pet and I shared a celebratory steak. It had most of it.",
    },
    PRIEST = {
        "I offered a small prayer of thanks, and a larger one concerning my repair bill.",
        "I healed myself out of sheer habit, though nothing ailed me.",
        "I gave thanks, then gave a lecture on the evils of standing in fire. Nobody listened.",
        "I meditated upon my growth, and then upon lunch.",
    },
    PALADIN = {
        "The Light, I am certain, was very proud. It shone on me rather smugly.",
        "I blessed everyone within reach. Some of them had not asked.",
        "I polished my hammer until I could see my own righteous face in it.",
        "I gave a short speech about justice to no one in particular.",
    },
    WARLOCK = {
        "My imp demanded a share of the credit. I gave it none.",
        "Somewhere, a demon updated its ledger of my soul. The terms are unchanged.",
        "I celebrated with a small and tasteful curse upon a passing chicken.",
        "My demons applauded, in their fashion, which is mostly hissing.",
    },
    DRUID = {
        "I celebrated in every shape I possess, one after another.",
        "I took the form of a bear to dance, as bears dance better.",
        "I told a tree about it. The tree was supportive.",
        "I danced like a moonkin, which is to say badly and with great joy.",
    },
    SHAMAN = {
        "The elements rumbled their approval. Or else it was my stomach.",
        "I set down a totem in honor of the day and, as ever, forgot to pick it up.",
        "I asked the spirits what they thought. They said it was about time.",
        "I thanked the earth, the fire, the water and the air, and then my own good self.",
    },
}

F.classDeath = {
    WARRIOR = {
        "In fairness, I had charged in first. I always charge in first.",
        "My rage bar was full. So, alas, was the graveyard.",
        "I shouted my battle cry. It proved to be my last cry, for a while.",
    },
    MAGE = {
        "I had meant to cast Frost Nova. I cast nothing at all, and with great conviction.",
        "Mine armor is cloth. I was reminded of this most sharply.",
        "I blinked, as mages do. Straight into more of them.",
    },
    ROGUE = {
        "Vanish, it transpires, doth not make one invisible to death.",
        "I was attacked from behind, which I found deeply unsporting. That is my trick.",
        "I had my daggers poisoned and ready. I had not, however, my wits.",
    },
    HUNTER = {
        "My pet looked on, wounded more in pride than in body.",
        "I feigned death. This time I was not feigning.",
        "I ran out of arrows at the worst moment, which is the only moment one runs out of arrows.",
    },
    PRIEST = {
        "I healed every soul in the land save, somehow, mine own.",
        "My last thought was that someone ought to heal me. Then I remembered who the healer was.",
        "My shield broke, my mana ran dry, and my dignity went with them.",
    },
    PALADIN = {
        "I had my divine shield ready. I simply forgot to raise it.",
        "The Light was with me. It merely declined to intervene.",
        "I meant to heal myself and instead blessed the beast that slew me.",
    },
    WARLOCK = {
        "My demon sniggered. I heard it plainly.",
        "I traded my health for mana one time too many.",
        "My voidwalker was taking the blows quite nicely, until it was not.",
    },
    DRUID = {
        "I was a bear, then a cat, then a corpse.",
        "I tried every shape I know. None of them was \"alive.\"",
        "I went to heal myself, and found I was still a cat.",
    },
    SHAMAN = {
        "The spirits had counseled against it. I did not listen to the spirits.",
        "My totems stood proudly on, guarding my corpse with great devotion.",
        "I waited for my reincarnation. It was not ready. Of course it was not ready.",
    },
}

---------------------------------------------------------------------------
-- Race asides (keys are the game's race tokens; Scourge is the Undead)
---------------------------------------------------------------------------

F.raceDeath = {
    Scourge = {
        "Being already dead once, I found the experience less novel than most.",
        "I lost an arm in the struggle. I found it afterward; it was not mine.",
    },
    Gnome = {
        "Being but three feet tall, I had at least the shortest distance to fall.",
        "I had a device for exactly this situation. It exploded.",
    },
    Dwarf = {
        "My beard, thank the Titans, came through unharmed.",
        "I blame the ale. I usually blame the ale. The ale is usually guilty.",
    },
    Tauren = {
        "The bigger they are, as the saying goes. I am very big.",
        "I fell like a great tree, and with a great deal more noise.",
    },
    NightElf = {
        "Ten thousand years of life, and this is how I spend them.",
        "I shadowmelded too late, and too visibly.",
    },
    Orc = {
        "An orc doth not weep. An orc doth, however, sulk.",
        "For the Horde, I said. The Horde did not come.",
    },
    Troll = {
        "I shall regenerate from this, given time and a strong drink.",
        "Stay away from the voodoo, they tell me. It was not the voodoo.",
    },
    Human = {
        "Stormwind shall hear none of this.",
        "I am a hero of the Alliance, and I died like a farmer's goose.",
    },
}

F.raceZone = {
    Gnome = {
        "Nobody here, I noted, had built anything with sufficient cogs.",
        "I could see at least four things here that would be improved by a small explosion.",
    },
    Dwarf = {
        "I judged the local ale before I judged anything else.",
        "The stonework here was shoddy. I said so, at length, to a wall.",
    },
    NightElf = {
        "The trees here were very young. Practically saplings. Mere centuries.",
        "I missed the moonlight of home, and the absence of goblins.",
    },
    Scourge = {
        "The locals regarded me with that look the living reserve for us.",
        "Lovely place. Far too alive for my taste.",
    },
    Tauren = {
        "I ducked under the first doorway. Then the second.",
        "The Earth Mother is here too, I felt it. She seemed a little surprised to see me.",
    },
    Orc = {
        "I looked about for something to conquer and, finding nothing, ate lunch.",
        "The land seemed peaceful. I resolved to keep an eye on it.",
    },
    Troll = {
        "I took a long look at the place and decided it be needing more voodoo.",
        "I stood tall, which for a troll is very tall indeed, and surveyed my new domain.",
    },
    Human = {
        "I wondered at once who owned it, and whether they paid their taxes to Stormwind.",
        "I made a note to complain to the king about the roads.",
    },
}

---------------------------------------------------------------------------
-- Classic-era level moments
---------------------------------------------------------------------------

F.levelMoments = {
    [10] = "My first talent point! I spent it at once, and very likely unwisely.",
    [20] = "At the twentieth level the land seemed a little less eager to kill me. Only a little.",
    [30] = "Thirty levels. I have begun to give advice to those of lower level, unasked.",
    [40] = "The fortieth level: at last I might learn to ride, if only I had the gold. I had not the gold.",
    [50] = "Fifty levels. The end of the road is in sight, and so, regrettably, is Un'Goro Crater.",
}

-- Levels that mean something to one class in particular (new stances,
-- forms, demons, steeds). Used instead of the general moment above.
F.classLevelMoments = {
    WARRIOR = {
        [10] = "The trainer taught me to stand defensively. I had been doing it accidentally for weeks.",
        [30] = "I learned the berserker's stance, which is the same as my usual stance, but angrier.",
    },
    HUNTER = {
        [10] = "At last I tamed a beast of mine own! It bit me at once, which I took for affection.",
        [40] = "I put on mail at last, and clanked about the place most proudly.",
    },
    WARLOCK = {
        [10] = "I summoned my first voidwalker. It said nothing, which I appreciated.",
        [20] = "A succubus answered my call. My reputation in the inn did not survive it.",
        [30] = "I bound a felhunter to my will. It sniffed at my spells as if they had gone off.",
        [40] = "My felsteed arrived in a gout of flame. I saved a fortune on stabling.",
    },
    PALADIN = {
        [12] = "I learned to raise the fallen. I suspect I shall mostly be raising myself.",
        [40] = "A warhorse of mine own! The Light provideth, and I hardly had to pay.",
    },
    DRUID = {
        [10] = "I learned the form of the bear. I have not stopped growling since.",
        [16] = "I learned to become a sea lion. I swam in circles for an hour, purely for science.",
        [20] = "I learned the form of the cat. I knocked three things off a table straightaway.",
        [30] = "I learned the travel form, and outran everyone on the road who had paid for a horse.",
    },
    MAGE = {
        [20] = "I learned to teleport home. I have no intention of ever walking anywhere again.",
    },
    ROGUE = {
        [20] = "I learned the art of poisons. Supper at my table is now strictly at your own risk.",
    },
    SHAMAN = {
        [10] = "The spirits of fire granted me a totem. I named it, and they told me not to.",
        [20] = "I learned the ghost wolf's form. I howled at nothing in particular.",
        [30] = "The spirits of air answered me at last. They were very breezy about it.",
        [40] = "I put on mail at last, and rattled with every step.",
    },
    PRIEST = {
        [10] = "I learned the first of my people's own prayers, and felt very special indeed.",
    },
}

---------------------------------------------------------------------------
-- Places: a remark for the first visit to some of the famous lands.
-- Keyed by the zone's English name; other clients simply skip these.
---------------------------------------------------------------------------

F.zoneRemarks = {
    ["Elwynn Forest"] = { "A gentle land of farms and kobolds. The kobolds were less gentle." },
    ["Westfall"] = { "The fields were full of scarecrows that walked, which seemed wrong to me." },
    ["Redridge Mountains"] = { "Gnolls everywhere, and a lake I was told not to swim in. I swam in it." },
    ["Duskwood"] = { "It was always night here. I resolved to keep my candle lit and my wits about me.", "I heard howling in the woods, and pretended it was the wind." },
    ["Stranglethorn Vale"] = { "Jungle, tigers, raptors and pirates, and every one of them in a foul mood.", "I had been warned about this place. The warnings were insufficient." },
    ["The Barrens"] = { "The Barrens went on, and on, and then on a little further.", "Somebody nearby was asking where Mankrik's wife was. I did not know. Nobody knew." },
    ["Durotar"] = { "Red earth, hot sun, and scorpids under every rock. Home, of a sort." },
    ["Mulgore"] = { "Rolling green plains and a great many plainstriders. Peaceful, by the standards of Azeroth." },
    ["Teldrassil"] = { "A whole world growing on one tree. I tried not to think about falling off." },
    ["Darkshore"] = { "Darkshore was dark, and also a shore. The name was very honest." },
    ["Dun Morogh"] = { "Snow up to my knees. Some folk had snow up to their beards." },
    ["Loch Modan"] = { "A great dam, a fine lake, and dwarves who would talk of nothing else." },
    ["Wetlands"] = { "It was wet. Whoever names these lands doth not waste words." },
    ["Tirisfal Glades"] = { "Gloomy, grey, and smelling of rot. The Forsaken seemed to like it." },
    ["Silverpine Forest"] = { "A forest of worgen and wet fur. I kept to the road." },
    ["Hillsbrad Foothills"] = { "Pleasant hills, if one ignored the endless fighting over them." },
    ["Ashenvale"] = { "A deep and ancient wood. I felt watched by every tree, and some of them were." },
    ["Thousand Needles"] = { "I did not count the needles. Someone ought to." },
    ["Desolace"] = { "Desolace was desolate. I had hoped the name was a jest. It was not." },
    ["Dustwallow Marsh"] = { "Mud, mosquitoes, and a dragon somewhere in the south. I did not go south." },
    ["Tanaris"] = { "Sand in my boots, my packs and my teeth. The goblins sold me water at a scandalous price." },
    ["Feralas"] = { "Ancient ruins, giant trees and yetis. I did not expect yetis." },
    ["Un'Goro Crater"] = { "Dinosaurs. Actual dinosaurs. Large ones. Hungry ones." },
    ["Silithus"] = { "Bugs. A whole land of bugs. I checked my bedroll twice that night." },
    ["Winterspring"] = { "Snow, and furbolgs, and a great many frostsabers looking at me as if I were supper." },
    ["Felwood"] = { "The trees were sick and so, very quickly, was I." },
    ["Azshara"] = { "Beautiful ruins by the sea. Everyone who lived here met a bad end, which seemed a poor sign." },
    ["Badlands"] = { "The Badlands earned their name. I saw nothing good, and then a dragon." },
    ["Searing Gorge"] = { "Hot enough to cook an egg on my helm. I tried. It worked." },
    ["Burning Steppes"] = { "Everything was on fire, including some things I am not sure should burn." },
    ["Blasted Lands"] = { "A great dark portal and nothing but ash. Nobody comes here for the scenery." },
    ["Swamp of Sorrows"] = { "Every swamp is sorrowful, I think. This one simply admitted it." },
    ["Arathi Highlands"] = { "Raptors, ogres, and a farm that everyone seemed to be fighting over." },
    ["Alterac Mountains"] = { "Cold mountains full of ogres and old grudges." },
    ["The Hinterlands"] = { "Wildhammer dwarves on gryphons, and trolls who wished they were not there." },
    ["Western Plaguelands"] = { "The plague had touched everything here. I held my breath and hurried." },
    ["Eastern Plaguelands"] = { "Worse than the west, and the west was very bad." },
    ["Deadwind Pass"] = { "A lonely pass with a dark tower in it. I did not go in. Not yet." },
    ["Moonglade"] = { "A peaceful glade where nobody may fight. I felt strangely rested." },
}

---------------------------------------------------------------------------
-- Famous foes: a remark the first time one of them kills me. `match` is
-- found anywhere in the killer's name, ignoring case.
---------------------------------------------------------------------------

F.knownFoes = {
    { match = "hogger", lines = { "Hogger! Every hero of Elwynn hath a tale of Hogger. Now I have mine." } },
    { match = "mor'ladim", lines = { "Mor'Ladim walked the woods of Duskwood, and I walked straight into him." } },
    { match = "stitches", lines = { "Stitches came lurching up the road, and the road was not wide enough for us both." } },
    { match = "murloc", lines = { "A murloc. One cannot fight just one murloc. They come in dozens, gurgling.", "The murloc gurgled in triumph. I shall hear that gurgle in my dreams." } },
    { match = "kobold", lines = { "Slain by a kobold, a creature that wears a candle on its head. I shall never live it down." } },
    { match = "defias", lines = { "The Defias Brotherhood claimed another victim, and also my coin." } },
    { match = "gnoll", lines = { "Gnolls are not clever, but there were a great many of them." } },
    { match = "raptor", lines = { "The raptor was fast. I was not." } },
    { match = "harpy", lines = { "The harpy shrieked, swooped and won. Mostly she shrieked." } },
    { match = "ogre", lines = { "The ogre hit me once. Once was sufficient." } },
    { match = "spider", lines = { "A spider. Why must it always be spiders?" } },
    { match = "bear", lines = { "Bears are not to be trifled with. I trifled with one." } },
    { match = "whelp", lines = { "Slain by a whelp. A baby dragon. I shall not dwell on this." } },
    { match = "skeleton", lines = { "Beaten by a pile of bones, and not even a very large pile." } },
}

---------------------------------------------------------------------------
-- Professions
---------------------------------------------------------------------------

-- Learning a profession (rank 1), then the ranks 75 / 150 / 225 / 300.
F.profession = {
    learned = {
        "{When} I took up {skill}. A hero must have something to do between quests.",
        "I learned the trade of {skill}. My trainer warned me it would take years. I said I had all evening.",
        "I became an apprentice in {skill}, and began to look at everything as raw material.",
    },
    [75] = {
        "My {skill} reached seventy-five. No longer an apprentice! I hurried to a trainer to be made a journeyman.",
        "Seventy-five points of {skill}. I am a journeyman now, and insufferable about it.",
    },
    [150] = {
        "One hundred and fifty in {skill}. The trainers began to call me an expert, though only to my face.",
        "My {skill} reached one hundred and fifty. I have begun to give unasked advice on the subject.",
    },
    [225] = {
        "Two hundred and twenty-five in {skill}! I am become an artisan, and must now find someone who can teach me more.",
        "My {skill} reached two hundred and twenty-five. Folk now come to me with requests, and rarely with payment.",
    },
    [300] = {
        "Three hundred in {skill}: there is no more to learn. I am a master of my craft, and I wish someone had told me sooner how much it would cost.",
        "{skill}, mastered! Three hundred points. I stood a while admiring my handiwork and the hole in my purse.",
    },
}

-- Profession asides, keyed by the English name.
F.professionAside = {
    Mining = { "I hit a great many rocks. Some of them hit back.", "Every copper vein in the land now calls to me. I cannot ignore them." },
    Herbalism = { "I picked every flower in sight. The druids were not pleased.", "I now stop mid-battle to pick a weed. My companions despair." },
    Skinning = { "I do not wish to speak of how I practice. The wolves would not approve." },
    Blacksmithing = { "My arms ache, my ears ring, and I have made many, many copper bracers." },
    Leatherworking = { "I made more armor kits than any adventurer could ever need. I sold them back to the vendor." },
    Tailoring = { "I sewed so many linen bandages and shirts that I dream of linen." },
    Engineering = { "I have lost my eyebrows twice. They grew back. Mostly." , "Something exploded. That is how one knows it is working." },
    Alchemy = { "I drank a few of my failures. I could hear colors for an hour." },
    Enchanting = { "I disenchanted a perfectly good pair of boots. It seemed right at the time." },
    Fishing = { "I sat by the water for hours, catching mostly boots.", "The fish of Azeroth fear me now. Or else they pity me." },
    Cooking = { "I have cooked everything from boar ribs to things I would rather not name." },
    ["First Aid"] = { "I bandaged myself so often I have begun to look like a mummy." },
}

---------------------------------------------------------------------------
-- Running jokes
---------------------------------------------------------------------------

-- Slain by the same foe more than once. {nth} is "second", "third"...
F.nemesis = {
    [2] = {
        "{killer} again! We are become old acquaintances, {killer} and I.",
        "Slain once more by {killer}. I had hoped never to write that name twice.",
        "{killer}, again. I am beginning to take this personally.",
        "Slain a second time by {killer}. Twice is a coincidence; I refuse to let it become a pattern.",
    },
    [3] = {
        "{killer} slew me for the {nth} time. I begin to suspect a grudge.",
        "The {nth} time {killer} hath bested me. I have started to learn its habits; it hath clearly learned mine.",
        "{killer} slew me for the {nth} time. I have begun to dream of {killer}, and they are not good dreams.",
        "The {nth} time! {killer} must surely be keeping count. I certainly am.",
    },
    [5] = {
        "Slain by {killer}. Naturally. I have begun to set a place for {killer} at supper.",
        "{killer}, for the {nth} time. Our feud shall be sung of one day, though not kindly to me.",
        "{killer} and I met again, as we seemingly must. The outcome was as ever.",
        "{killer}, for the {nth} time. At this point I am a regular customer.",
        "Felled by {killer} once more. I would send a letter of complaint, if I knew where it lived. I know exactly where it lives.",
    },
}

-- Died again within ten minutes of the last death.
F.deathStreak = {
    "Scarcely had the spirit healer bid me farewell than I returned to her. ",
    "Twice within the hour! ",
    "I had barely found my corpse before I needed another. ",
    "Back again so soon! ",
    "I had scarcely shaken off the last death before this one. ",
    "Two in a row. ",
}

-- Total deaths reached a round number.
F.deathMilestone = {
    [1] = "My first death in these pages. Surely also the last.",
    [10] = "That maketh ten deaths in all. The spirit healer hath begun to call me by name.",
    [25] = "Five and twenty deaths. I am told there is a discount after thirty.",
    [50] = "My fiftieth death. I have composed a short speech for the spirit healer; she was unmoved.",
    [100] = "One hundred deaths. I am less an adventurer than a recurring event.",
}

-- The first purple item ever.
F.firstEpic = {
    "My very first purple treasure: {item}! I held it up to the light for an unseemly length of time.",
}

-- Every tenth new land.
F.zoneMilestone = "That maketh {n} lands I have walked. My boots wish it were fewer."
-- ({n} is spelled out: "ten", "twenty"...)

---------------------------------------------------------------------------
-- The real-world clock (the player's own time, not the game's)
---------------------------------------------------------------------------

F.lateNightOpening = {
    "Sleep being for lesser folk, I took up the road in the small hours.",
    "The candle was low and the hour indecent, yet I set forth.",
    "Long past any honest bedtime, I opened this book once more.",
}

F.earlyMorningOpening = {
    "I rose before the sun, which is to say before good sense, and set forth.",
}

---------------------------------------------------------------------------
-- Chapter epilogues (only for finished chapters)
---------------------------------------------------------------------------

F.epilogue = {
    death = {
        "And so ended a day upon which I died {times}. I regret nothing, save all of it.",
        "I closed my eyes that night, and was glad it was for sleep alone.",
        "I have now seen the inside of more graveyards than most gravediggers.",
        "Tomorrow I shall be more careful. I say this every night.",
        "I lay awake counting my deaths, which was faster than counting sheep and less restful.",
    },
    level = {
        "I lay down that night {levels} level{levelsS} mightier, and no wiser.",
        "I went to bed taller in spirit, if not in stature.",
        "My trainer will be pleased. My purse, less so.",
        "I fell asleep dreaming of what I might learn next. Mostly I dreamed of the cost.",
        "I closed the day a little stronger than I began it. That is all one can ask.",
    },
    loot = {
        "I counted my treasures by candlelight. Then I counted them again.",
        "My packs were heavy and my heart was light.",
        "I fell asleep clutching my best find, like a dragon with its hoard.",
        "I slept with my pack under my pillow, which was most uncomfortable and entirely necessary.",
        "Tomorrow I shall sell half of it. Tonight, I am rich.",
    },
    zone = {
        "My boots were worn, and my map more so.",
        "I fell asleep with the shape of new lands still behind my eyes.",
        "My flight master hath begun to greet me like an old friend.",
        "My feet are sore and my map is full of new ink.",
        "I wondered, before sleep, what lay past the next hill. Probably more murlocs.",
    },
    group = {
        "I went to my rest with new names in my book, and, I hope, none of them cross with me.",
        "Good company maketh a long road short. Today the road was very short.",
        "I shall remember those I met today, or at least their names, or at least some of their names.",
        "We parted friends. A rare and fine thing in Azeroth.",
        "I went to bed feeling less alone in the world, and more watched by it.",
    },
    collect = {
        "I bade my new companion goodnight. It did not reply, but I felt it understood.",
        "I fell asleep with my new companion beside me, which is to say on my face.",
        "My stable groweth. My purse, accordingly, shrinketh.",
        "I could not stop looking at my new companion. It could not stop looking at my food.",
        "I am collecting friends now. Most of them have four legs.",
    },
    achievement = {
        "I polished my new honors before bed. They did not need it.",
        "I went to bed with my honors on display, in case anyone visited.",
        "A day worth remembering, and I have made very sure to remember it.",
        "I shall mention today's honors at every opportunity, and several that are not.",
        "Proud work. I slept like a hero.",
    },
    quest = {
        "I fell asleep counting my rewards. Mostly they were green boots.",
        "Every questgiver in the land was pleased with me. I was pleased with myself, which is less rare.",
        "My feet ached from running errands. Heroism, it transpires, is mostly errands.",
        "I went to bed with an empty quest log and a full heart. The quest log was full again by morning.",
        "Another day of helping strangers. Not one of them offered to help me back.",
    },
    craft = {
        "I washed the soot from my hands and called it a day well spent.",
        "No great deeds today, but a great many useful things. Someone must make the bandages.",
        "My hands smell of my trade. There are worse smells. I have smelled them.",
        "Tomorrow, more work. Tonight, a little pride.",
        "I counted what I had made and found it good, if lumpy.",
    },
    diary = {
        "I had more to say than to do, it seemeth. So be it.",
        "I wrote more than I fought today. My quill is sharper than my sword.",
        "Some days are for doing. Today was for thinking, and writing it down.",
        "My thoughts are now on paper, and my head is lighter for it.",
        "I closed this book with ink on my fingers and nothing on my conscience.",
    },
    mixed = {
        "A day of every sort of thing. I shall sleep well.",
        "And that was the day. Not a quiet one.",
        "A full day, by any reckoning. I shall need a long sleep, and a longer breakfast.",
        "Too much happened to remember it all. Good thing I wrote it down.",
        "Every sort of day in one. Azeroth doth not believe in doing things by halves.",
    },
    quiet = {
        "Not every day need be a saga.",
        "A quiet day. I suspect the world needed one, and so did I.",
        "I did little today, and did it well.",
        "No dragons, no glory, and no deaths. I shall take it.",
        "A slow day. My sword has never been so clean.",
    },
    lateNight = {
        "I put down my pen as the sky began to pale. Sleep, I am told, is a thing other people do.",
        "The birds had begun to sing as I finally slept. They were mocking me.",
        "I put out the candle long after any sensible person. I regret it already.",
        "It was nearly morning when I lay down. Tomorrow's me shall be very cross with tonight's me.",
    },
}

---------------------------------------------------------------------------
-- Epithets: earned from how the hero actually plays (all chapters)
---------------------------------------------------------------------------

-- Checked in order; the first that fits is used.
F.epithets = {
    { title = "the Undying (Eventually)", test = function(s) return s.death >= 50 end },
    { title = "the Oft-Slain", test = function(s) return s.death >= 10 and s.death >= s.loot and s.death >= s.zone end },
    { title = "the Unbowed", test = function(s) return s.maxLevel and s.death <= 3 end },
    { title = "the Ascended", test = function(s) return s.maxLevel end },
    { title = "the Acquisitive", test = function(s) return s.loot >= 8 and s.loot > s.zone and s.loot > s.group end },
    { title = "the Companionable", test = function(s) return s.group >= 6 and s.group > s.zone end },
    { title = "the Dutiful", test = function(s) return s.quests >= 200 and s.quests > s.death * 10 end },
    { title = "the Industrious", test = function(s) return s.profession >= 5 and s.profession > s.zone and s.profession > s.death end },
    { title = "the Wanderer", test = function(s) return s.zone >= 8 end },
    { title = "the Scribbler", test = function(s) return s.diary >= 5 and s.diary > s.death end },
    { title = "the Unlucky", test = function(s) return s.death >= 5 end },
    { title = "the Hopeful", test = function() return true end },
}

-- {nth} words
F.ordinals = {
    "first", "second", "third", "fourth", "fifth", "sixth", "seventh", "eighth", "ninth", "tenth",
    "eleventh", "twelfth", "thirteenth", "fourteenth", "fifteenth", "sixteenth", "seventeenth",
    "eighteenth", "nineteenth", "twentieth",
}

---------------------------------------------------------------------------
-- Real life: when and how long you played (the player's own clock)
---------------------------------------------------------------------------

-- Opening remarks. The first one that fits opens the chapter; a second that
-- fits is added after it. {days} {nth} {zone} as usual.

-- Holidays, keyed "month-day" (Pilgrim's Bounty is worked out separately).
F.holidays = {
    ["12-24"] = "It being the eve of Winter Veil, I hung a stocking by the inn's hearth. The innkeeper took it down.",
    ["12-25"] = "It being Winter Veil, I wore a festive hat and fought no one I was not already fighting.",
    ["12-31"] = "The last day of the year. I resolved to finish it with something worth writing down.",
    ["1-1"] = "A new year! I resolved to die less. We shall see.",
    ["2-14"] = "Love was in the air, and also, faintly, a perfume of most dubious origin.",
    ["4-1"] = "The first of April. I trusted nothing and no one, least of all the mailbox.",
    ["6-21"] = "Midsummer! I leapt the bonfires, and mostly cleared them.",
    ["7-4"] = "The Fourth of July. I set off fireworks in {zone} and was asked, politely, to stop.",
    ["10-31"] = "Hallow's End! Even the Forsaken seemed festive, which is to say slightly less grim.",
}
F.pilgrimsBounty = "Pilgrim's Bounty! I ate until my armor protested, then ate a little more."

F.anniversary = {
    "One year to the day since I began this journal. I have aged; the journal, more so.",
}

-- Coming back after time away, by the most days that apply.
F.absence = {
    { days = 30, lines = {
        "It had been {days} days since last I wrote. I blew the dust from these pages and tried to remember who I was.",
        "{days} days away! My bank had grown cobwebs, and I had forgotten which button did what.",
    } },
    { days = 7, lines = {
        "{days} days had passed since my last entry. Azeroth, I trust, had managed without me.",
        "After {days} days away, I found my packs exactly as I had left them: full of rubbish.",
    } },
    { days = 3, lines = {
        "After {days} days away, I returned to the road.",
        "{days} days of rest. My sword had missed me, or so I chose to believe.",
    } },
}

F.dayStreak = "The {nth} day running that I have taken up this book."
F.sittingsToday = "My {nth} sitting this day. I am nothing if not devoted."

F.weekday = {
    fridayNight = "A Friday evening, and I spent it here. I regret nothing.",
    monday = "It was a Monday. Even heroes dread them.",
    weekendMorning = "A lazy weekend morning; the road could not wait for breakfast.",
    lunch = "I stole an hour at midday, as one does.",
}

-- Closing remarks by session length (added to the chapter's epilogue).
F.duration = {
    short = "A brief outing; I had scarcely laced my boots.",
    long = "Some {hours} hours upon the road without proper rest. My legs have lodged a formal complaint.",
    marathon = "{hours} hours and more! I am no longer certain what the sun looks like.",
}

-- Title page: the whole journey in numbers.
F.journey = "Upon the road {days} day{daysS}, across {sittings} sitting{sittingsS}, some {hours} hour{hoursS} in all."

---------------------------------------------------------------------------
-- Pace and pride
---------------------------------------------------------------------------

F.fastLevel = {
    [2] = "Two levels within the hour! The trainers can scarce keep up.",
    [3] = "Three levels in so short a span. I have become a blur.",
}
F.slowLevel = "It had been {days} days since last I grew. I had begun to fear I was finished growing."
F.deathAfterLevel = "Not ten minutes mightier, and already slain. Pride goeth before a fall, and so did I."

---------------------------------------------------------------------------
-- Favorite places, gold, reunions, and your own words
---------------------------------------------------------------------------

-- Arriving in the same land for the 10th / 25th / 50th / 100th time.
F.haunt = {
    [10] = {
        "{zone} hath become mine old haunt. Ten times now I have come here, and still the wolves do not know my name.",
        "Back in {zone}, for the tenth time. The innkeeper no longer asks what I will have.",
    },
    [25] = {
        "Five and twenty visits to {zone}. I have begun to give directions to strangers, mostly wrong ones.",
    },
    [50] = {
        "My fiftieth return to {zone}. I am less a visitor here than a piece of the furniture.",
    },
    [100] = {
        "One hundred times to {zone}. They should name a road after me. They have not.",
    },
}

-- Reaching 10 / 100 / 1000 gold for the first time.
F.wealth = {
    [10] = "Ten gold pieces to my name! I jingled as I walked, and walked more than strictly necessary.",
    [100] = "One hundred gold! I could at last afford a proper steed, or a great many cheeses. I thought long on the cheeses.",
    [1000] = "A thousand gold. I am wealthy beyond the dreams of the goblins, and they dream very large.",
}

-- Grouping again with someone not seen for two weeks or more.
F.reunion = {
    "{When} I fell in again with {names}, whom I had not seen in many a day. We spoke of old times, and old wipes.",
    "A reunion! {names} and I traveled together once more, as though no time had passed. Much time had passed.",
    "Who should I meet in {zone} but {names}, my companion of days gone by. I pretended to remember everything.",
}

-- The session's takings, added to the chapter's closing lines. {money} is "3 gold and 20 silver".
F.money = {
    gain = {
        "I was richer by {money} by day's end, and poorer only in dignity.",
        "My purse was heavier by {money}. I shook it, to hear the difference.",
        "I came home {money} richer, and spent the evening deciding what not to buy with it.",
        "{Money} the richer! I bit one of the coins, as I have seen others do. I do not know why they do it.",
    },
    loss = {
        "I ended the day {money} the poorer. The repair bills alone were a scandal.",
        "Some {money} departed my purse this day, and I could not say where most of it went.",
        "I was {money} poorer by nightfall. Adventure is a fine thing, but it is not a cheap one.",
        "My purse lost {money} this day. I have checked it twice, in case the coins were hiding.",
    },
    -- Ending a sitting with less than a silver to my name (from level 10 on).
    broke = {
        "I ended the day with scarcely a copper to my name. Heroes, it transpires, are not well paid.",
        "My purse was empty enough to echo. I shall eat wolf meat until further notice.",
        "I had not a silver left by nightfall. I am rich in experience, which buyeth nothing.",
    },
    -- A big repair bill ({repair}) on a day that cost money overall.
    repairs = {
        "The blacksmith took {repair} to mend my armor. He smiled the whole time.",
        "I paid {repair} in repairs. Dying is free; it is the armor that costeth.",
        "Repairs alone cost me {repair}. The blacksmith hath named his new house after me.",
    },
    -- A good day selling to merchants ({sold}) on a day that made money.
    merchant = {
        "I sold my odds and ends to the merchants for {sold}. One man's broken tooth is another man's profit.",
        "The merchants paid me {sold} for my rubbish. I did not argue. I did not dare.",
        "{Sold} from the merchants, for things I had been carrying about in my packs for days. Never let it be said that hoarding doth not pay.",
    },
}

-- A single merchant visit that earned a new record (at least 5 gold, and
-- half again the last record). {money} is the amount.
F.bigSale = {
    "I emptied my packs onto a merchant's counter and walked away {money} the richer. He looked as surprised as I.",
    "A merchant paid me {money} for one armful of loot. I have never felt so much like a goblin.",
    "{Money} from a single sale! I rattled as I walked away, and walked away slowly, so folk would hear.",
}

---------------------------------------------------------------------------
-- Quests (counted, not written up one by one)
---------------------------------------------------------------------------

-- Milestones in quests completed. {quest} is the quest's title, in quotes.
F.questMilestone = {
    [1] = {
        "My very first task in these pages: {quest}. Done, and done well, or at any rate done.",
        "I completed {quest}, the first of what I suspect will be very many errands.",
    },
    [10] = {
        "With {quest} I had finished ten tasks. I have begun to recognize the look of a person who wants ten of something.",
    },
    [25] = {
        "Five and twenty tasks done, the latest being {quest}. I have collected more bear parts than any honest person should.",
    },
    [50] = {
        "Fifty tasks completed, the fiftieth being {quest}. I can no longer pass a yellow exclamation mark without stopping.",
    },
    [100] = {
        "One hundred tasks! {quest} was the hundredth. I have now killed ten of nearly everything.",
    },
    [250] = {
        "Two hundred and fifty tasks, ending with {quest}. The questgivers of Azeroth have learned my name, and some have learned to hide.",
    },
    [500] = {
        "Five hundred tasks completed. {quest} was the five hundredth, and no easier than the first.",
    },
    [750] = {
        "Seven hundred and fifty tasks. I finished {quest} and realized I no longer read what the quests say. I simply know.",
    },
    [1000] = {
        "One thousand tasks! {quest} was the thousandth. Somewhere a bard is composing a very long and very dull ballad about me.",
    },
}

-- Picking up a quest with the log already full.
F.questLogFull = {
    "My quest log was full: twenty tasks, all urgent, none begun. I felt very important.",
    "I could carry no more tasks. Twenty folk were waiting on me, and I was picking flowers.",
    "My quest log was filled to bursting. I shall have to abandon something, or someone.",
}

-- Added to the chapter's closing. {done} {Done} {taken} {Taken}
F.questDay = {
    -- Ten or more quests finished in one sitting.
    busy = {
        "{Done} tasks completed in one sitting. I have run so many errands I could open a shop.",
        "I finished {done} tasks, was thanked {done} times, and was paid chiefly in green boots.",
        "{Done} tasks done! Half of Azeroth owes me a favor, and the other half is about to ask one.",
    },
    -- Picked up far more than were finished.
    hoarder = {
        "I took up {taken} tasks and finished but {done}. The rest I shall surely get to. Surely.",
        "{Taken} new tasks, {done} finished. My quest log is less a list than a wish.",
    },
}

-- Quoting the last /diary line of a chapter in its closing.
F.diaryQuote = {
    "Of all the day, I shall remember chiefly what I wrote: \"{text}\"",
    "As I set down at the time: \"{text}\" I stand by it.",
    "And let it be remembered, in mine own words: \"{text}\"",
}
