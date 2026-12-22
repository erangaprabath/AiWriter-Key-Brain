//
//  SinglishWords.swift
//  KeyboardUI (shared)
//
//  Common Sinhala words as people type them in English letters, with their
//  usual spellings. Autocorrect (WordCorrector) never changes these, and
//  puts a missing or swapped letter back into them ("yanwa" → "yanawa").
//  Spelling variants are listed on purpose, so one is never "corrected"
//  into another: Singlish has no single right spelling.
//  Lowercase, English letters only.
//

enum SinglishWords {
    static let all: Set<String> = Set(ordered)

    /// Where a word sits in the list: the usual spelling comes before its
    /// variants (gedara, gedera), so it wins when both are one slip away.
    static let rank: [String: Int] = Dictionary(ordered.enumerated().map { ($1, $0) }, uniquingKeysWith: min)

    private static let ordered: [String] = """
    mama mata mage magee mageth mawa mamath mamai api apita apey ape apige apiwa apith
    oya oyaa oyata oyage oyagee oyawa oyath oyala oyalata oyalage umba umbata umbe umbage umbala
    eya eyaa eyata eyage eyawa eyala eyalata eyalage eyath eka ekak ekath ekka ekkala ekkath
    meka mekak mekath oka okak okath araka arak arakath kauda kawda kawuda kaage kageda
    mokada mokadda mokakda mokak mokuth mokut monawada monawa monawath monada mona
    kohomada kohomda kohomadha kohoma koheda kohe koheth kawadda kawadada kiyada kiyak
    ehema ehemai ehemada ehenam mehema mehemai ohoma ohomai ithin itin ithinm
    hari harima harii harida harri nane nehe naha naa nathi nathnam neda nedda neththam
    ow owu owa ou ane aney anee anith anika anik
    machan machang mchn malli mallii akka akki aiya ayya nangi nangii amma ammi ammo
    thaththa thaththi appachchi appa achchi seeya aachchi baappa loku podi punchi
    yaluwa yaluwo yaluwe ban bn ado adoo bro sis
    ela elakiri patta supiri niyamai niyama hodai hondai honda hondata hodata hoda
    narakai naraka puluwan puluwanda puluwannam bari bariya baha baya bayai epa epaa
    ona onae onee oney one onida oni onima
    kiyanna kiyala kiyanawa kiyanne kiwwa kiwa kiyapan kiyapanko kiyannako kiyannam
    yanawa yanne yanna yannam yamu yamuda yan yanda giya giyaa giyada giyath gihin
    enawa enne enna ennam ena enda aawa awa awe aawe awada aawada eewa
    karanawa karanne karanna karannam kala kale kalada karala karapan karanko karannako
    balanna balanawa balanne balapan baluwa bala balala balannako balamu
    dannawa danne danna dannam dan dannaha dannawada dennam denna dena dunna dunne
    ganna gannawa ganne gaththa gatta gattha gannam gannako
    kanawa kanne kanna kaewa kewa kaawa kanda kaema kema kaama kama
    bonawa bonne bonna biwwa biwa bomu
    nidaganna nidagaththa nidi nida nidimathai nidimatai
    wada weda wadak wedak wadata wedata wada karanawa
    wela welawa welawata welawe welawak paya payak payen winadi winadiyak
    dawasa dawase dawasak dawasema heta heta udeta ada adha ada rae ree rea rata rate
    iye iyee ude udema udeta hawasa hawase raa raata dahawal
    dan dannam danma passe passata kalin kalinma issara issarahata aye ayeth ayith ayi ai
    tikak tika tikka tikkak tikakin godak godaak godaka godakma okkoma okkotama hama hamoma
    kauruth kawruth kisima kisi kisiwek kisiwekuth
    nisa nisaa hinda hinde ihata yata issaraha langa langata
    gana gena gedara gedarata gedare gedera gedarath
    iskole iskola panthi panthiya class campus office wedata
    salli sallith ganan gaana mila
    hoyanna hoyala hoyanawa hambuna hambuwa hambuwenna hambawela hamba
    katha katha karanna kathakaranna kathawa kathakala kathakaramu
    sindu sinduwa sindu ahanna ahala ahuwa ahanawa ahapan
    penawa penne peni penna pennanna pennuwa dakka dakkada dakina dakinna dakinnam
    hithanna hithala hithuwa hithanawa hithenawa hithe hitha hithata hithin
    adare adarei aadarei adarey aasai asai asay kemathi kamathi kamati
    prashna prashnaya prashnayak aulak awlak aul awl sapa sanipa sanipen leda ledak
    hondin hodin parissamen ikmanata ikmanin hemin hemihita
    lassanai lassana lassanata kalakanni duka dukai dukak sathutui sathutu santhosai santhosa
    thama thawa thawama thawath thawa tikak
    neththan nathnam ethakota ethakotath ethanin ethana methana methanin
    issella palaweni dewani
    """.split(whereSeparator: \.isWhitespace).map(String.init)
}
