-- Chronicle: Lore
-- Remarks drawn from the history of Azeroth as it stands in the Classic era
-- (and the new lands of WoW: Forever), so the journal knows where it is.
--
-- Places are keyed by the zone's English name, as the game reports it; on
-- other clients these simply don't match and the journal carries on without
-- them. Lines under Alliance or Horde are only used by that faction.
--
-- Adds to the tables in Flavor.lua; loaded after it.

local ADDON_NAME, ns = ...
local F = ns.Flavor

---------------------------------------------------------------------------
-- The lands, with a little history
---------------------------------------------------------------------------

F.zoneLore = {
    -- Eastern Kingdoms
    ["Elwynn Forest"] = {
        "Northshire Abbey rang its bells as I passed. Every hero of Stormwind starteth there, or so the brothers claim.",
        "I stopped at the Lion's Pride Inn in Goldshire, where every adventurer in the kingdom seemeth to stop, and few seem to leave.",
    },
    ["Westfall"] = {
        "Once the breadbasket of Stormwind; now the Defias Brotherhood rob every farm in it. The People's Militia holdeth Sentinel Hill, barely.",
        "They say Edwin VanCleef and his stonemasons rebuilt Stormwind and were never paid for it. Westfall payeth the price of that grudge.",
    },
    ["Redridge Mountains"] = {
        "Lakeshire stood bravely against gnolls on one side and Blackrock orcs on the other. Its bridge, I was told, is forever being repaired.",
    },
    ["Duskwood"] = {
        "Darkshire's Night Watch guard the town against worgen, ghouls and worse. Nobody in Duskwood sleeps well, least of all the dead.",
        "The townsfolk spoke of Stitches, an abomination sewn together by a man named Abercrombie. I resolved not to meet either.",
    },
    ["Stranglethorn Vale"] = {
        "Booty Bay belongeth to the goblins of the Steamwheedle Cartel, and they will sell you anything, including your own boots back.",
        "Old Gurubashi ruins lie all through the jungle. The trolls who built them worshipped Hakkar the Soulflayer, and some still do.",
    },
    ["Dun Morogh"] = {
        "The cold here is the friendly sort, if you are a dwarf. Kharanos smelled of the Thunderbrew Distillery from a mile off.",
        "To the west lieth Gnomeregan, once the gnomes' great city, now poisoned and overrun by troggs and a traitor named Thermaplugg.",
    },
    ["Loch Modan"] = {
        "The Stonewrought Dam holdeth back the whole loch. Dark Iron dwarves have been seen near it, which worried everyone very much.",
    },
    ["Wetlands"] = {
        "Menethil Harbor was half sunk in the marsh. In the east the Dragonmaw orcs still hold Grim Batol, where once they kept red dragons in chains.",
    },
    ["Tirisfal Glades"] = {
        "These were the farmlands of Lordaeron before the plague. Now the Forsaken farm here, though I dare not ask what they grow.",
        "The Scarlet Crusade hold their Monastery to the north. They hate the undead, and anyone who looketh at them strangely.",
    },
    ["Silverpine Forest"] = {
        "Shadowfang Keep looketh down on the forest. Archmage Arugal dwelleth there, who summoned the worgen and could not send them home again.",
    },
    ["Hillsbrad Foothills"] = {
        "Southshore and Tarren Mill glare at each other across the hills, and every so often do more than glare.",
        "Durnholde Keep stands in ruins here. It was there that Thrall was kept as a slave, before he broke his chains and freed his people.",
    },
    ["Alterac Mountains"] = {
        "The kingdom of Alterac sold out mankind to the Horde in the Second War. Its last loyalists now call themselves the Syndicate, and rob travelers.",
        "Beyond the snows lieth Dalaran, the city of mages, shut away behind a great violet dome since Archimonde laid waste to it.",
    },
    ["Arathi Highlands"] = {
        "Here was Arathor, the first kingdom of men. Its great fortress, Stromgarde, is now overrun by ogres and bandits, with a few loyal soldiers holding on.",
    },
    ["The Hinterlands"] = {
        "The Wildhammer dwarves of Aerie Peak ride gryphons and drink like it is a contest. It is, and they win.",
        "Vilebranch trolls keep Jintha'Alor up in the hills, and they keep it very unfriendly.",
    },
    ["Western Plaguelands"] = {
        "Andorhal was the grain city where the plague was spread. On the isle of Caer Darrow stands Scholomance, a school for necromancers.",
        "I passed Uther the Lightbringer's tomb. Even the Scourge, they say, give it a wide berth.",
    },
    ["Eastern Plaguelands"] = {
        "Stratholme burned here, by the hand of Prince Arthas himself. The Argent Dawn hold Light's Hope Chapel, where the Light once struck down a whole army of the dead.",
        "Above the land hangeth Naxxramas, the floating citadel of Kel'Thuzad. I did not look at it for long.",
    },
    ["Badlands"] = {
        "Uldaman lieth buried here, a vault of the Titans, full of stone guardians and the troggs who crawled out of it.",
    },
    ["Searing Gorge"] = {
        "The Thorium Brotherhood keep a camp here, Dark Iron dwarves who would rather trade than fight. A rare sort of dwarf.",
    },
    ["Burning Steppes"] = {
        "This land burned when the Dark Iron sorcerer-thane Thaurissan called Ragnaros the Firelord into the world. It hath been burning since.",
        "Blackrock Mountain looms over everything here: the Dark Irons below, the Blackrock orcs above, and a black dragon at the very top.",
    },
    ["Blasted Lands"] = {
        "Here stands the Dark Portal, through which the Horde first came to Azeroth. Nethergarde Keep watcheth it day and night.",
    },
    ["Swamp of Sorrows"] = {
        "In the swamp lieth the sunken Temple of Atal'Hakkar, which the green dragons drowned to stop the trolls from summoning their blood god.",
    },
    ["Deadwind Pass"] = {
        "Karazhan, the tower of the mad magus Medivh, stands empty in the pass. Mostly empty. The ravens did not seem to think so.",
    },

    -- Kalimdor
    ["Durotar"] = {
        "Thrall named this land for his father, Durotan. It is harsh and red and the orcs love every rock of it.",
        "Sen'jin Village is home to the Darkspear trolls, who lost their islands to the witch doctor Zalazane and found a home with the Horde.",
    },
    ["Mulgore"] = {
        "The tauren roamed these plains for ages before Cairne Bloodhoof united them with the Horde's help against the centaur.",
    },
    ["The Barrens"] = {
        "The Crossroads guard the heart of the Barrens. The Wailing Caverns lie south, where the druid Naralex dreameth a nightmare that will not end.",
        "The quilboar of Razorfen guard their thorny mounds as fiercely as if they held gold. They hold mostly thorns.",
    },
    ["Teldrassil"] = {
        "Teldrassil is a new world tree, grown by Archdruid Fandral Staghelm without the blessing of the dragons. Some folk think it shows.",
    },
    ["Darkshore"] = {
        "Auberdine stands among the ruins of the Highborne, who dwelt here before the Sundering broke the world.",
    },
    ["Ashenvale"] = {
        "In this forest Grom Hellscream slew the demigod Cenarius, and later the pit lord Mannoroth, freeing the orcs from their blood curse.",
    },
    ["Stonetalon Mountains"] = {
        "The goblins of the Venture Company are felling the old forests here with great saws. The trees would object, if they could.",
    },
    ["Thousand Needles"] = {
        "On the Shimmering Flats the goblins and gnomes race their machines against each other. Both sides explode, but the goblins do it louder.",
    },
    ["Desolace"] = {
        "The centaur clans of Desolace fight each other without end. They are said to be the children of the demigod Zaetar and the earth princess Theradras.",
    },
    ["Dustwallow Marsh"] = {
        "Lady Jaina Proudmoore ruleth Theramore, where orc and human first made peace. Somewhere in the south, a black dragon keepeth a lair.",
    },
    ["Tanaris"] = {
        "Gadgetzan is a goblin town, and its bruisers keep the peace with great enthusiasm. In the far south, the Sandfury trolls guard Zul'Farrak.",
        "Somewhere in these dunes, they say, the bronze dragons keep the Caverns of Time. I saw only sand.",
    },
    ["Feralas"] = {
        "Here lieth Eldre'Thalas, the old Highborne city now called Dire Maul. Ogres hold its courtyards; something stranger holdeth its library.",
    },
    ["Un'Goro Crater"] = {
        "The Titans shaped this crater, they say, and left the giant beasts to roam it. The beasts have kept up the roaming with great energy.",
    },
    ["Silithus"] = {
        "Behind the Scarab Wall lieth Ahn'Qiraj, home of the Qiraji and the silithid swarms. The Cenarion Circle watch it, and they look worried.",
    },
    ["Felwood"] = {
        "The Burning Legion's touch hath sickened every tree here. The Shadow Council lurketh at Jaedenar, still serving masters long gone.",
    },
    ["Winterspring"] = {
        "Everlook is a goblin town in the snow, where they will sell you a cup of cocoa for the price of a sword.",
    },
    ["Azshara"] = {
        "These ruins were the playground of Queen Azshara's Highborne, before her magic drew in the Burning Legion and the Sundering drowned her city.",
    },
    ["Moonglade"] = {
        "Nighthaven is holy to druids of every race. Keeper Remulos, son of Cenarius, watcheth over it, and the druids keep the peace.",
    },

    -- The capitals
    ["Stormwind City"] = {
        "Stormwind, rebuilt by the stonemasons after the First War. The boy king Anduin sits the throne, with Highlord Bolvar Fordragon ruling in his stead while King Varian is missing.",
        "At court I met Lady Katrana Prestor, the king's adviser. She smiled at me in a way I did not like at all.",
    },
    ["Ironforge"] = {
        "Ironforge is carved into the very mountain. King Magni Bronzebeard ruleth from the Great Forge, and the Explorers' League digs up the past in their hall.",
        "The gnomes of Gnomeregan live here now, in Tinker Town, since their city was lost. They are making the best of it, loudly.",
    },
    ["Darnassus"] = {
        "Darnassus sits atop Teldrassil, ruled by Tyrande Whisperwind, High Priestess of Elune. The moonwells glowed as I walked by.",
    },
    ["Orgrimmar"] = {
        "Thrall built Orgrimmar and named it for Orgrim Doomhammer, the warchief before him. The orcs here are free, and proud of it.",
    },
    ["Thunder Bluff"] = {
        "The tauren built their city on the high mesas, reached by great lifts. High Chieftain Cairne Bloodhoof ruleth here, wise and very large.",
    },
    ["Undercity"] = {
        "Beneath the ruins of Lordaeron's capital lieth the Undercity, the home of Lady Sylvanas Windrunner and her Forsaken.",
        "The Royal Apothecary Society bubbled away below. They are brewing something, and I did not ask what.",
    },

    -- Dungeons and raids
    ["The Deadmines"] = {
        "The Deadmines, beneath Moonbrook: Edwin VanCleef's hidden harbor, where the Defias build a great ship for their revenge.",
    },
    ["Wailing Caverns"] = {
        "In the Wailing Caverns the druids of the Fang have twisted the beasts, while their leader Naralex dreameth in torment.",
    },
    ["Ragefire Chasm"] = {
        "Beneath Orgrimmar, in Ragefire Chasm, the Burning Blade cult and the troggs plot against the Warchief. Bold of them.",
    },
    ["Shadowfang Keep"] = {
        "Shadowfang Keep, once the seat of Baron Silverlaine, now Archmage Arugal's den of worgen.",
    },
    ["The Stockade"] = {
        "The Stormwind Stockade: the city's prison, where the prisoners have taken over. The guards are mostly waiting outside.",
    },
    ["Blackfathom Deeps"] = {
        "Blackfathom Deeps, a sunken temple of Elune, now held by naga and the Twilight's Hammer cult.",
    },
    ["Gnomeregan"] = {
        "Gnomeregan, the lost city of the gnomes, irradiated and overrun. Mekgineer Thermaplugg, the traitor, still ruleth its ruins.",
    },
    ["Razorfen Kraul"] = {
        "Razorfen Kraul, a maze of thorns where the quilboar hide. Charlga Razorflank commandeth them from the heart of it.",
    },
    ["Razorfen Downs"] = {
        "In Razorfen Downs the Scourge have reached the quilboar, led by the lich Amnennar the Coldbringer.",
    },
    ["Scarlet Monastery"] = {
        "The Scarlet Monastery: the stronghold of the Crusade, where High Inquisitor Whitemane and Commander Mograine lead their zealots.",
    },
    ["Uldaman"] = {
        "Uldaman, a Titan vault, where the stone keeper Archaedas guardeth secrets about the origins of the dwarves.",
    },
    ["Zul'Farrak"] = {
        "Zul'Farrak, city of the Sandfury trolls. Somewhere in its sacred pool lurketh Gahz'rilla, a great hydra they worship.",
    },
    ["Maraudon"] = {
        "Maraudon, where the earth princess Theradras dwelleth, and where the centaur began, and where Zaetar's spirit still lingers.",
    },
    ["The Temple of Atal'Hakkar"] = {
        "The sunken temple of the Atal'ai trolls, who still try to summon Hakkar. The green dragon Eranikus guardeth it, and not happily.",
    },
    ["Blackrock Depths"] = {
        "Blackrock Depths, the Dark Iron city, where Emperor Dagran Thaurissan ruleth, with Princess Moira Bronzebeard at his side.",
    },
    ["Blackrock Spire"] = {
        "Blackrock Spire, where Warchief Rend Blackhand leadeth the Dark Horde, and the black dragons nest above.",
    },
    ["Dire Maul"] = {
        "Dire Maul, once Eldre'Thalas. The last Highborne, the Shen'dralar, still hide in its library.",
    },
    ["Scholomance"] = {
        "Scholomance, the school of necromancy in the crypts of Caer Darrow. Darkmaster Gandling teacheth there, and his pupils do not graduate alive.",
    },
    ["Stratholme"] = {
        "Stratholme, still burning. The Scourge hold one half under Baron Rivendare; the Scarlet Crusade hold the other.",
    },
    ["Molten Core"] = {
        "The Molten Core, beneath Blackrock Mountain, where Ragnaros the Firelord waiteth to be summoned. I wished him a long nap.",
    },
    ["Onyxia's Lair"] = {
        "Onyxia's Lair, the den of the Brood Mother herself. I hoped her whelps were asleep. They were not.",
    },
    ["Blackwing Lair"] = {
        "Blackwing Lair, the top of the spire, where Nefarian, son of Deathwing, worketh on his chromatic experiments.",
    },
    ["Zul'Gurub"] = {
        "Zul'Gurub, the Gurubashi capital, where the priests have summoned Hakkar the Soulflayer back into the world.",
    },
    ["Ruins of Ahn'Qiraj"] = {
        "The Ruins of Ahn'Qiraj, the outer city of the Qiraji, ruled by General Rajaxx and Ossirian the Unscarred.",
    },
    ["Ahn'Qiraj"] = {
        "The Temple of Ahn'Qiraj, where the Old God C'Thun sleepeth, and dreameth, and waiteth.",
    },
    ["Naxxramas"] = {
        "Naxxramas, the floating necropolis of Kel'Thuzad. I tried not to think about how far below the ground was.",
    },

    -- The new lands of WoW: Forever
    ["Zephras Isle"] = {
        "Zephras Isle, which once floated in Skywall, the realm of the air, until the air spirits that held it aloft fell silent.",
        "The Skyborne made their home here, Highborne exiles who bonded with the spirits of the wind. Thendal Village was busy with them.",
    },
    ["Mount Hyjal"] = {
        "Mount Hyjal, where Archimonde fell and the World Tree was given in sacrifice. The mountain still beareth the scars.",
    },
    ["Shen'dralas"] = {
        "Shen'dralas, hidden between Mulgore and Desolace. Its secrets tie the Shen'dralar of Eldre'Thalas to the centaur clans, or so I was told.",
    },
    ["Riverglades"] = {
        "The Riverglades: rivers, glades, and ogres who have been kidnapping travelers. I kept to the middle of the road.",
    },
    ["The Riverglades"] = {
        "The Riverglades: rivers, glades, and ogres who have been kidnapping travelers. I kept to the middle of the road.",
    },
    ["Krol'dok Stronghold"] = {
        "Krol'dok Stronghold, an ogre fortress whose outrunners have been snatching travelers off the roads. I intended to stop that.",
    },
    ["Hall of Thanes"] = {
        "The Hall of Thanes, deep beneath Ironforge. The dwarves have been keeping something down here.",
    },
    ["Ruins of Lordaeron"] = {
        "The ruins of Lordaeron's capital, above the Undercity, where King Terenas once ruled before his son came home.",
    },
    ["City of Dalaran"] = {
        "Dalaran, the city of the Kirin Tor, ruined by Archimonde and hidden behind its violet dome. At last I set foot inside.",
    },
    ["Dalaran"] = {
        "Dalaran, the city of the Kirin Tor, ruined by Archimonde and hidden behind its violet dome. At last I set foot inside.",
    },
    ["Alcaz Prison"] = {
        "A prison upon Alcaz Island, off the coast of Dustwallow Marsh. Its prisoners had other plans than staying put.",
    },
    ["Alcaz Island Prison"] = {
        "A prison upon Alcaz Island, off the coast of Dustwallow Marsh. Its prisoners had other plans than staying put.",
    },
    ["Blackmaw Hold"] = {
        "Blackmaw Hold, behind a great gate in the north of Azshara. Something within is corrupting the land around it.",
    },
    ["The Shaper's Terrace"] = {
        "The Shaper's Terrace in Un'Goro, a work of the Titans. The stones still hum with their making.",
    },
    ["Shaper's Terrace"] = {
        "The Shaper's Terrace in Un'Goro, a work of the Titans. The stones still hum with their making.",
    },
    ["The Barrow Deeps"] = {
        "The Barrow Deeps, an ancient prison beneath Kalimdor. Whatever it was built to hold, it was built to hold it forever.",
    },
    ["Hyjal Summit"] = {
        "Hyjal Summit, where the night elves, orcs and humans stood together against the Burning Legion. I stood where they stood.",
    },
}

-- Lines that depend on whose side I am on.
F.zoneLoreFaction = {
    ["Ashenvale"] = {
        Alliance = { "The Sentinels of Astranaar fight the Warsong orcs for every tree. I counted myself a Sentinel, at least for the afternoon." },
        Horde = { "The Warsong Clan log Ashenvale for the Horde, and the night elves take it very personally indeed." },
    },
    ["Hillsbrad Foothills"] = {
        Alliance = { "Southshore was glad to see me. Tarren Mill, across the hills, was not." },
        Horde = { "Tarren Mill welcomed me. Southshore, across the hills, did not." },
    },
    ["Stormwind City"] = {
        Horde = { "I walked into Stormwind City, a Horde adventurer in the heart of the Alliance. The guards noticed. All of them." },
    },
    ["Ironforge"] = {
        Horde = { "I came to Ironforge uninvited. The dwarves were very welcoming, with their axes." },
    },
    ["Darnassus"] = {
        Horde = { "I reached Darnassus. Nobody of the Horde is meant to reach Darnassus. The Sentinels agreed." },
    },
    ["Orgrimmar"] = {
        Alliance = { "I walked through the gates of Orgrimmar, Alliance colors and all. It was a short visit." },
    },
    ["Thunder Bluff"] = {
        Alliance = { "I came to Thunder Bluff. The tauren were very calm about it, until they were not." },
    },
    ["Undercity"] = {
        Alliance = { "I crept into the Undercity. The Forsaken looked at me as if I were an ingredient." },
    },
}

---------------------------------------------------------------------------
-- The great foes of the age. `exact` means the killer's name must match
-- exactly, so Onyxia's whelps don't count as Onyxia herself.
---------------------------------------------------------------------------

local function foe(match, line, exact)
    table.insert(F.knownFoes, 1, { match = match, lines = { line }, exact = exact })
end

foe("edwin vancleef", "Edwin VanCleef, kingpin of the Defias, cut me down on the deck of his own ship. Stormwind still owes him money, he says.", true)
foe("archmage arugal", "Archmage Arugal slew me in Shadowfang Keep. He summoned the worgen; I am told he regrets it. He did not regret this.", true)
foe("mutanus the devourer", "Mutanus the Devourer rose from Naralex's nightmare and devoured me. The name, at least, was fair warning.", true)
foe("mekgineer thermaplugg", "Mekgineer Thermaplugg, the traitor of Gnomeregan, slew me among the ruins he made.", true)
foe("archaedas", "Archaedas, the stone keeper of Uldaman, woke and crushed me. The Titans built their guardians well.", true)
foe("gahz'rilla", "Gahz'rilla rose from the sacred pool of Zul'Farrak and froze me where I stood.", true)
foe("princess theradras", "Princess Theradras, the earth itself in anger, buried me in Maraudon.", true)
foe("emperor dagran thaurissan", "Emperor Dagran Thaurissan of the Dark Irons slew me in his own throne room. The princess looked away.", true)
foe("warchief rend blackhand", "Warchief Rend Blackhand of the Dark Horde cut me down in Blackrock Spire.", true)
foe("darkmaster gandling", "Darkmaster Gandling of Scholomance expelled me, in the most final way.", true)
foe("baron rivendare", "Baron Rivendare, master of Stratholme, slew me on his own doorstep. His horse looked on.", true)
foe("ragnaros", "Ragnaros the Firelord slew me. BY FIRE BE PURGED, he said, and I was.", true)
foe("onyxia", "Onyxia, the Brood Mother, slew me in her lair. I did not even see her take a deep breath.", true)
foe("nefarian", "Nefarian, son of Deathwing, slew me atop Blackrock. He found it very amusing.", true)
foe("hakkar", "Hakkar the Soulflayer, the blood god of the Gurubashi, drank my life away in Zul'Gurub.", true)
foe("c'thun", "C'Thun, the Old God, looked upon me. That was enough.", true)
foe("kel'thuzad", "Kel'Thuzad, the lich, slew me in his own citadel. I shall try not to come back as one of his.", true)

---------------------------------------------------------------------------
-- Race asides with a little history
---------------------------------------------------------------------------

local function more(tbl, race, lines)
    tbl[race] = tbl[race] or {}
    for _, line in ipairs(lines) do table.insert(tbl[race], line) end
end

more(F.raceZone, "Human", { "I thought of Stormwind, rebuilt from its ashes. Humans rebuild. It is what we do best." })
more(F.raceZone, "Dwarf", { "I felt for the stone underfoot. We are children of the Titans' earthen, or so the Explorers' League insists." })
more(F.raceZone, "NightElf", { "I gave thanks to Elune for safe passage, and to Tyrande, who would surely have done the same." })
more(F.raceZone, "Gnome", { "I thought of Gnomeregan, and Thermaplugg, and swore again that we shall take it back." })
more(F.raceZone, "Orc", { "Thrall freed us from the internment camps. Every new land I walk is a land I walk free." })
more(F.raceZone, "Troll", { "Vol'jin taught us that the Darkspear bow to no one. I bowed to no one in this land either." })
more(F.raceZone, "Tauren", { "The Earth Mother watcheth over all lands. Cairne says so, and Cairne is rarely wrong." })
more(F.raceZone, "Scourge", { "The Lich King once held my mind. Now I go where I please, by the grace of Lady Sylvanas." })
more(F.raceDeath, "Scourge", { "The Lich King's voice was silent, at least. Small mercies." })
more(F.raceDeath, "NightElf", { "My spirit ran swift as a wisp back to my body. Elune, it seems, is not finished with me." })

-- The Skyborne of WoW: Forever (the race token is a guess; unknown tokens are skipped).
more(F.raceZone, "Skyborne", {
    "I missed the winds of Zephras Isle. The air here lieth still and heavy.",
    "I looked up at the sky, as my people always do, and wondered whether the spirits of the air could hear me here.",
})
more(F.raceDeath, "Skyborne", {
    "I fell. We Skyborne are meant to be good at falling. I was not.",
    "The winds did not catch me. The winds have not caught us in a long while.",
})
