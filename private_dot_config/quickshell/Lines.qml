pragma Singleton
// The small talk: what the launcher, the calendar and the timer say, picked at
// random. Each list is dealt like a pack of cards, so that nothing comes back
// before all the others had their turn. (Most were written by three Haikus.)
import QtQuick
import Quickshell

Singleton {
    id: root
    property var packs: ({})
    property var last: ({})

    function pick(kind) {
        let pack = packs[kind] ?? []
        if (!pack.length) {
            pack = lines[kind].slice()
            for (let i = pack.length - 1; i > 0; i--) {
                const j = Math.floor(Math.random() * (i + 1));
                [pack[i], pack[j]] = [pack[j], pack[i]]
            }
            if (pack.length > 1 && pack[pack.length - 1] === last[kind]) pack.unshift(pack.pop())
        }
        last[kind] = pack.pop()
        packs[kind] = pack
        return last[kind]
    }

    readonly property var lines: ({
        // the empty search field
        where: [
            "Where to?", "Where are we headed?", "Destination, please", "Next stop, perhaps?",
            "Which way to the sea?", "Where to, and why?", "Mind the gap. Where to?", "The map is patient",
            "Name a place, any place", "No rush. Where to?", "Which stop, traveller?", "Where shall we alight?",
            "Where does the line go?", "Somewhere quiet?", "Wherever the rails lead", "Take your time. Where?",
            "Let the line decide", "Where to, when ready", "Your destination, hm?", "Chart a course",
            "Where to, Captain?", "Where does the rabbit lead?", "Any stop in mind?", "Enter coordinates",
            "Where, in superposition?", "Plot a route, navigator", "Stations await your word"
        ],
        // no app or file found
        lost: [
            "No service to this destination", "This line doesn't go there", "The train has never been there",
            "Not on any route I know", "Even the timetable is baffled", "The rails end well before that",
            "Sorry, that stop was cancelled", "Searched every line. Nothing.", "The rails don't reach that far",
            "Not on this line, perhaps another", "Lost in the tunnels, it seems", "The tracks wander elsewhere",
            "That one hasn't been built yet", "It's quiet here; nothing matches", "Off the map, I'm afraid",
            "Here be dragons, and no such app", "The timetable is silent on this", "Even the Minotaur found nothing",
            "This route exists only in a fairy tale", "Beyond the edge of the map", "The cartographers never drew this",
            "Searched the whole network twice", "It fell down the rabbit hole", "Not in this galaxy's timetable",
            "Shall we ask the cartographer?"
        ],
        // no recent file or folder by that name
        forgotten: [
            "Nothing used recently by that name", "Not in your recent travels", "That one slipped the timetable",
            "That file took the long way", "Nothing recent answers to that", "Dusty in the archive, this one",
            "Long since left the platform", "Beyond the last few stops", "Left behind some stations back",
            "Not in the recent logbook", "Gone the way of the Cheshire cat", "That name left no footprints",
            "Not seen recently; a ghost?", "Recent history draws a blank", "The archivist shrugs",
            "Even the Library of Babel shrugs", "The recent past is silent here", "No footprints in the snow",
            "A breadcrumb trail gone cold"
        ],
        // no notifications missed
        calm: [
            "Nothing missed", "Nobody left without you", "The platform is empty", "All clear on the line",
            "The line is quiet", "Quiet on all platforms", "Nothing slipped past you", "Nothing left behind",
            "The board is blank", "All trains on time", "The rails are still", "No stragglers",
            "Nothing to chase", "All quiet on the line", "Not a single bell rang", "The owl has no news",
            "Silence, right on time", "No messages, no meteors", "Quiet as a library", "Hedgehogs: no news",
            "Not a ripple on the pond", "The tea is still warm", "The sea is calm", "Empty mailbox, full moon"
        ],
        // which app to open a file with; short, it shares the line with the file's name
        change: [
            "Open with…", "Open via…", "Ride with…", "Travel by…", "Hand it to…", "Take which line?",
            "Which app, then?", "Route it through…", "Send it by…", "Board which app?", "Pass it to…",
            "Change here for…", "Whose carriage?"
        ],
        // the timer has ended; the message below it says how long it was
        timer: [
            "Time is up", "The train has arrived", "Doors open, time's up", "The clock has pulled in",
            "Terminus reached, timer done", "The countdown has arrived", "Please alight, time's up",
            "Ding. The timer has arrived", "The sand has all fallen", "The bell has rung softly",
            "The hourglass has run out", "Cinderella's hour has struck", "The kettle has spoken",
            "Time has stepped off the train", "Your countdown has landed", "That's the last bell"
        ]
    })
}
