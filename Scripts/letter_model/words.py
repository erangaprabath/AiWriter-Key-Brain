"""Word lists for the next-letter model (see build_letter_model.py).

English words are in rough frequency order (most common first); the builder
gives each a Zipf weight from its rank. The other lists are common words as
people type them in English letters: no accents, chat spellings included.
"""

ENGLISH = """
the be to of and a in that have i it for not on with he as you do at this but his by from they we say her she or
an will my one all would there their what so up out if about who get which go me when make can like time no just him
know take people into year your good some could them see other than then now look only come its over think also back
after use two how our work first well way even new want because any these give day most us is are was were been has had
did does said going got made went thing things really very much more need feel ok okay yes yeah yep hey hi hello thanks
thank sorry please sure right here where why let tell call try ask leave put mean keep still should never always maybe
something nothing anything everything someone anyone everyone today tomorrow tonight yesterday morning night evening
week weekend month home office meeting meet message send sent text phone email chat reply link share check done ready
late soon later early again before last next long great little own old big high different small large place same
able home house life world school family friend friends love happy hope wish miss help job money pay buy free start
stop wait talk speak said say says saying told find found gave given show shows seen saw read write wrote written
open close run move live believe bring happen happened sit stand lose lost understand watch follow learn change lead
plan plans set turn hold hear heard play went coming doing having being getting making taking looking working thinking
already almost enough together without within during through between under around while until since though although
another each both few many such those every every less least best better worse bad nice cool fine sorry glad busy tired
sick hungry food lunch dinner breakfast coffee tea water car bus train drive walk way road city country number problem
question answer idea point part case fact group company system program government health service business price cost
time times hour hours minute minutes second seconds date dates birthday party trip travel ticket flight hotel
mom mum dad mother father brother sister son daughter wife husband baby boss team client customer manager teacher
student class lesson exam test project report document file files photo photos picture video music song movie game
news story book page word words name address number location office yourself myself himself herself ourselves
""".split()

CHAT = """
u ur pls plz thx tnx tmrw tmr ok okay lol omg btw idk imo gonna wanna gotta kinda dunno ya yea nah na hmm ah oh
wow yay haha hahaha lmao brb ttyl asap np ty yw gm gn bday msg msgs info pic pics vid fyi rn nvm k kk
""".split()

# Romanized South Asian, Arabic and Japanese, as typed in chats.
ROMANIZED = """
mama mata mage oya oyata oyage api apita apige eka ekak meka oka ara karanna karanawa karala kala yanawa yanna giya
enawa enna awa heta ada iye mokada mokakda kohomada kohenda koheda hari harida ne da nisa gedara gedarata wada wade
ehema mehema nathi naha epa puluwan puluwanda balanna bala kiyanna kiwwa kiyala denna dila ganna gaththa inne innawa
kanna kawa bonna hondai honda tika tikak kalin passe monawada mn mm amma thaththa malli nangi aiya akka machan
kya hai hain nahi nahin kaise kaisa ho main mein tum aap kal aaj chalo theek thik haan accha acha yaar kar karo
karna raha rahi rahe hoon hu bhai kuch bhi mera meri tera teri abhi kab kahan kyun kyu bas sab mujhe tujhe
enna epdi eppadi irukka iruka saptiya vaa va poda podi illa sari seri naan nee inniku naalaiku romba konjam paaru
ami tumi kemon acho bhalo ki keno kothay ekhon pore
habibi yalla inshallah mashallah wallah shukran ahlan keef kifak tamam
watashi desu masu arigatou arigato ashita kyou kaisha ikenai nani kore sore demo dakara onegai shimasu sumimasen
daijoubu ne yo ka wa ga wo ni de to mo kaigi onrain shiyou
""".split()

SPANISH = """
de la que el en y a los se del las un por con no una su para es al lo como mas pero sus le ya o este si porque esta
entre cuando muy sin sobre tambien me hasta hay donde quien desde todo nos durante todos uno les ni contra otros ese
eso ante ellos e esto mi antes algunos que unos yo otro otras otra el tanto esa estos mucho quienes nada muchos cual
poco ella estar estas algunas algo nosotros mis tu te ti tus ellas nosotras vosotros os mio mia tuyo tuya suyo nuestro
hola gracias por favor bien bueno buenos dias tardes noches manana hoy ayer ahora luego despues tiempo trabajo oficina
reunion casa amigo amiga familia mama papa hermano hermana hijo hija dinero comer cena almuerzo cafe agua llamar llamo
mensaje enviar envio puedo puedes puede podemos quiero quieres quiere vamos voy vas va tengo tienes tiene tenemos
hacer hago haces hace hacemos ir venir vengo viene ver veo vemos decir digo dice dijo saber se sabes sabe estoy estas
esta estamos soy eres somos son fue era online link enlace compartir hablar hablamos necesito necesitas claro vale
""".split()

FRENCH = """
de la le et les des en un une du est que il qui pas ne pour dans au sur se ce plus par je avec tout son mais on ou
comme sont nous vous elle ils sa aux ses y leur bien fait cette ete faire sans peut tous meme aussi deux entre ou
encore apres avant donc alors moi toi lui eux mon ma mes ton ta tes notre votre nos vos si tres trop peu beaucoup
bonjour bonsoir salut merci oui non demain aujourd hui hier maintenant toujours jamais temps travail bureau reunion
maison ami amie famille maman papa frere soeur fils fille argent manger diner dejeuner cafe eau appeler appelle message
envoyer envoie peux pouvez pouvons veux voulez voulons vais vas va allons avoir ai as avons avez ont etre suis es
sommes etes voir vois voit dire dis dit savoir sais sait parler parlons besoin lien partager ligne daccord bientot
""".split()
