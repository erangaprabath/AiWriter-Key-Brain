//
//  NextWords.swift
//  KeyboardUI (shared)
//
//  Next-word prediction: after a space, the suggestion bar offers the words
//  most likely to come next ("on my" → way, phone). Custom keyboards can't
//  use Apple's predictive text, so this has its own:
//  • a built-in list of common English chat and work phrases (below), and
//  • the user's own phrases, learned as they type, including their language
//    in English letters ("mata heta" → enna), which no dictionary has.
//  Everything stays on this device, in the keyboard's own storage, and
//  Settings › Keyboard › Clear learned words erases what it learned.
//  The Android app reads the same list (keep `builtInList` in step).
//

import Foundation

@MainActor
final class NextWords {

    static let shared = NextWords()

    /// A learned phrase is suggested once it has been typed this many times,
    /// so a one-off typo isn't.
    private static let minimumUses = 2
    /// Most contexts kept ("on my", "my"…); the least used go first.
    private static let limit = 4000
    private static let storageKey = "keyboard.learnedNextWords"
    private static let resetKey = "keyboard.learnedNextWords.reset"

    private struct Next: Codable {
        /// As last typed (keeps "WhatsApp", "I").
        var form: String
        var count: Int
        var lastUsed: TimeInterval
    }

    private let defaults: UserDefaults
    /// "on my" / "my" → next word (lowercased) → how often.
    private var learned: [String: [String: Next]]
    private var saveTask: Task<Void, Never>?

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: Self.storageKey),
           let saved = try? JSONDecoder().decode([String: [String: Next]].self, from: data) {
            learned = saved
        } else {
            learned = [:]
        }
    }

    // MARK: - Predicting

    /// Up to `limit` likely next words for the text before the cursor. Only
    /// right after a space that follows a word, and never at the start of a
    /// sentence (there the bar keeps the AI tools).
    func predictions(after context: String, limit: Int = 2) -> [String] {
        guard let words = Self.lastWords(in: context) else { return [] }
        let last = words[words.count - 1]
        let pair = words.count > 1 ? words[words.count - 2] + " " + last : nil

        var result: [String] = []
        var seen = Set<String>()
        func add(_ candidates: [String]) {
            for word in candidates where result.count < limit && seen.insert(word.lowercased()).inserted {
                result.append(word)
            }
        }
        // Their own phrases first, then the built-in list; longer context first.
        if let pair { add(learnedNext(pair)); add(Self.builtIn[pair] ?? []) }
        add(learnedNext(last))
        add(Self.builtIn[last] ?? [])
        return result
    }

    /// The last one or two words of the sentence, lowercased, when the text
    /// ends with a word and then a space. nil when a prediction doesn't fit:
    /// mid-word, after punctuation that ends a sentence, or an empty field.
    static func lastWords(in context: String) -> [String]? {
        guard context.hasSuffix(" "), !context.hasSuffix("  ") else { return nil }
        let text = context.dropLast()
        guard let end = text.last, end.isLetter || end == "'" || end == "\u{2019}" else { return nil }
        var words: [String] = []
        var current = ""
        for character in text.reversed() {
            if character.isLetter || character == "'" || character == "\u{2019}" {
                current.insert(character == "\u{2019}" ? "'" : character, at: current.startIndex)
                continue
            }
            if !current.isEmpty { words.insert(current.lowercased(), at: 0); current = "" }
            // A sentence or line ends here, or two words are enough.
            if ".!?\n".contains(character) || words.count == 2 { break }
            if character != " " { break }   // a comma, number or emoji: just the last word
        }
        if !current.isEmpty, words.count < 2 { words.insert(current.lowercased(), at: 0) }
        return words.isEmpty ? nil : Array(words.suffix(2))
    }

    private func learnedNext(_ context: String) -> [String] {
        guard let options = learned[context] else { return [] }
        return options.values
            .filter { $0.count >= Self.minimumUses }
            .sorted { $0.count != $1.count ? $0.count > $1.count : $0.lastUsed > $1.lastUsed }
            .prefix(3)
            .map(\.form)
    }

    // MARK: - Learning

    /// Remembers the word that ends `text` (no space after it yet) as coming
    /// after the one or two words before it in the same sentence.
    func learn(endingWith text: String) {
        guard let words = Self.lastWords(in: text + " "), words.count == 2 else { return }
        // The form as typed: the last word of `text`.
        let form = String(text.reversed().prefix { $0.isLetter || $0 == "'" || $0 == "\u{2019}" }.reversed())
            .replacingOccurrences(of: "\u{2019}", with: "'")
        guard (1...30).contains(form.count) else { return }
        record(form, after: words[0])
        if let before = Self.lastWords(in: String(text.dropLast(form.count))), before.count == 2,
           before[1] == words[0] {
            record(form, after: before[0] + " " + before[1])
        }
        if learned.count > Self.limit { prune() }
        scheduleSave()
    }

    private func record(_ form: String, after context: String) {
        let key = form.lowercased()
        var options = learned[context] ?? [:]
        var next = options[key] ?? Next(form: form, count: 0, lastUsed: 0)
        next.form = form
        next.count += 1
        next.lastUsed = Date().timeIntervalSince1970
        options[key] = next
        // Each context keeps its ten most used next words.
        if options.count > 10 {
            options = Dictionary(uniqueKeysWithValues: options.sorted {
                $0.value.count != $1.value.count ? $0.value.count > $1.value.count : $0.value.lastUsed > $1.value.lastUsed
            }.prefix(8).map { ($0.key, $0.value) })
        }
        learned[context] = options
    }

    /// Clears everything when the app asked (Settings › Clear learned words).
    func applyReset(token: String?) {
        guard let token, token != defaults.string(forKey: Self.resetKey) else { return }
        defaults.set(token, forKey: Self.resetKey)
        learned = [:]
        saveTask?.cancel()
        defaults.removeObject(forKey: Self.storageKey)
    }

    /// Drops the contexts used least, longest ago.
    private func prune() {
        func score(_ options: [String: Next]) -> (Int, TimeInterval) {
            (options.values.reduce(0) { $0 + $1.count }, options.values.map(\.lastUsed).max() ?? 0)
        }
        let keep = learned.sorted {
            let a = score($0.value), b = score($1.value)
            return a.0 != b.0 ? a.0 > b.0 : a.1 > b.1
        }.prefix(Self.limit * 9 / 10)
        learned = Dictionary(uniqueKeysWithValues: keep.map { ($0.key, $0.value) })
    }

    /// Saves a moment later, not on every word.
    private func scheduleSave() {
        saveTask?.cancel()
        saveTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(2))
            guard let self, !Task.isCancelled else { return }
            if let data = try? JSONEncoder().encode(self.learned) {
                self.defaults.set(data, forKey: Self.storageKey)
            }
        }
    }

    // MARK: - Built-in list

    /// "context|next next next", most likely first. Read once, on first use.
    static let builtIn: [String: [String]] = {
        var table: [String: [String]] = [:]
        for line in builtInList.split(separator: "\n") {
            let parts = line.split(separator: "|", maxSplits: 1)
            guard parts.count == 2 else { continue }
            // A context listed twice gets both lists, first one first.
            let key = String(parts[0]).trimmingCharacters(in: .whitespaces)
            var words = table[key] ?? []
            for word in parts[1].split(separator: " ").map(String.init) where !words.contains(word) {
                words.append(word)
            }
            table[key] = words
        }
        return table
    }()

    static let builtInList = """
    i|think have don't can't will was am just love need want know got miss
    i'm|not going so on in sorry just good coming at here fine
    im|not going so on in sorry just good coming at here fine
    i'll|be call send let text check do see try get
    i've|been got never just seen
    i'd|love like be say
    you|can are know have want were should guys too
    u|can are know have want r should too free up
    you're|welcome right so the not
    ur|welcome right so the not
    we|can are have should will need were could
    we're|going not on all here
    they|are were have said will don't
    it|is was will would's
    it's|ok fine not a so the been just
    its|ok fine not a so the been just
    that's|great good so it fine true right why what
    thats|great good so it fine true right why what
    this|is week weekend morning one time
    that|is was would sounds
    what|are is do time about happened's
    what's|up the your going happening
    whats|up the your going happening
    how|are was about is much long do many
    how's|it your the everything
    where|are is r do
    when|are is do will can
    why|not are is did do
    who|is are was
    can|you we i u
    could|you we i u
    would|you be love like
    will|be do you let
    should|be i we
    do|you u it not we
    don't|know worry think have want forget
    dont|know worry think have want forget
    didn't|know see get have
    can't|wait make believe come
    cant|wait make believe come
    won't|be make
    is|it that the this there
    are|you u we they there
    was|it a the so
    have|a you to fun been
    has|been to a
    had|a to been
    am|going not so
    be|there back home ready careful safe
    been|a so there
    get|home there back ready
    got|it home to a
    go|to home out back
    going|to out home
    gonna|be go get
    want|to some
    wanna|go come grab get
    need|to a help some
    let|me us you
    let's|go do meet talk catch
    lets|go do meet talk catch
    me|know too and
    my|way phone friend mom bad name
    your|way phone friend place number
    ur|way phone place number
    the|way best same meeting other morning
    a|lot bit good great few
    to|be do go the get see
    on|my the it way
    on my|way phone own
    in|the a my
    at|the home work
    for|the you a me your
    of|the course my
    and|I the then you
    but|I it the
    so|much I good sorry
    not|sure really yet bad
    just|got wanted saw now
    really|good nice
    very|much good
    too|much late
    so much|fun for
    thank|you u
    thanks|for so a
    thank you|so for very
    see|you u ya
    see you|soon tomorrow later there
    see u|soon tmrw later there
    talk|to later soon
    talk to|you u
    call|you me
    call me|when back later
    text|me you
    text me|when later
    sorry|for I
    sorry i|missed can't was
    please|let send call
    ok|cool see sure
    okay|cool see sure
    yeah|sure I that
    yes|I please
    no|worries problem way
    no worries|at
    hey|how what
    hi|how
    good|morning night luck idea
    good morning|everyone
    happy|birthday new
    happy birthday|to
    love|you u
    love you|too so
    miss|you u
    miss you|too so
    i miss|you u
    i love|you u it
    i think|so it we I
    i have|to a been
    i want|to
    i need|to a
    i can|do help
    i can't|wait make come
    i don't|know think have
    i will|be send call
    i'll|be call
    i'm|going so not
    i'm on|my
    i am|going not so
    how are|you u
    how was|your it
    how about|you u
    what are|you u
    what do|you u
    what time|is
    are you|free coming ok sure
    are u|free coming ok sure
    do you|want have know
    do u|want have know
    can you|send please help call
    can u|send please help call
    would you|like
    let me|know check see
    let us|know
    i'll be|there home back late
    will be|there late
    be there|in soon
    there in|5 10
    on the|way
    in the|morning meeting
    at the|moment
    for the|meeting late
    looking|forward
    looking forward|to
    have a|good great nice
    take|care
    take care|of
    good night|sleep
    sleep|well
    running|late
    be|careful
    on|time
    by|the
    after|work
    before|the
    from|work home
    with|you u me
    about|it the
    my way|home there now
    way|home there to back
    home|now soon
    there|in soon now
    hope|you u it so
    hope you|are re have
    hope u|are r have
    feel|better free like
    feeling|better good sick
    get well|soon
    well|done
    great|job idea day
    nice|to one day
    nice to|meet see
    meet|you u
    meet you|there at
    meeting|at today tomorrow
    the meeting|is at today
    send|me you it the
    send me|the a
    send you|the a
    please|find check let
    please find|the attached
    find|the attached
    attached|the
    as|soon well
    as soon|as
    as soon as|possible I
    kind|regards
    best|regards wishes
    regards|from
    dear|sir all
    hope this|helps
    let me|know check see
    let you|know
    know|if what how
    let me know|if when what
    if|you u it I
    if you|need have want can
    if u|need have want can
    any|questions time news
    sounds|good great fine
    sounds good|to
    that sounds|good great
    no|problem worries way
    not|sure really yet bad
    i'm not|sure
    im not|sure
    not sure|if what
    right|now away
    on|my the it way
    work|today tomorrow
    going to|be the
    gonna|be go get
    i'm going|to
    im going|to
    i was|just going thinking
    was just|thinking wondering
    wondering|if
    just|got wanted saw now
    just wanted|to
    wanted|to
    to|be do go the get see
    want to|go come meet
    wanna|go come grab get hang
    grab|lunch dinner coffee
    for|the you a me your
    lunch|today tomorrow
    dinner|tonight
    coffee|tomorrow later
    today|is
    tomorrow|morning
    this|is week weekend morning one time
    next|week time month
    last|night week time
    all|good the set
    are you|free coming ok sure there home
    r u|free coming ok sure there home
    r|u
    where r|u
    where are|you u
    where u|at
    where you|at
    what r|u
    whats|up the your going happening
    omg|I
    lol|I
    haha|yeah
    btw|I
    tbh|I
    ngl|I
    idk|what
    i know|right
    you know|what
    happy new|year
    merry|christmas
    congrats|on
    congratulations|on
    good luck|with
    i hope|you u
    later|today
    call you|later back
    call u|later back
    i'll call|you u
    i'll send|it you the
    i'll let|you u
    i'll be|there home back late
    i will|be send call let
    i'll|be call send let text check
    be back|soon
    be home|soon
    almost|there done
    nearly|there done
    are we|still meeting
    still|on there
    is it|ok
    is that|ok
    it's|ok fine not a so the been just
    did you|get see
    did u|get see
    have you|seen got
    have u|seen got
    same|here
    ok see|you u
    i love you|so
    good night|sleep
    goodnight|sleep
    sweet|dreams
    miss you|too so
    can't wait|to
    cant wait|to
    wait|for
    """
}
