# Writes descriptions + promotional text per App Store language and checks limits.
import json, pathlib

TERMS = "https://key-brain.vercel.app/terms"
PRIVACY = "https://key-brain.vercel.app/privacy"

C = {}

C["English (U.K.)"] = dict(
promo="Type the way you talk, in Singlish, Hinglish, Tanglish or Arabizi, and send clear, natural English in one tap. Works in every chat app, email and more.",
desc=f"""Type the way you talk. Send perfect English.

Key Brain is an AI keyboard for people who think in their own language. Type Singlish, Hinglish, Tanglish, Manglish, Roman Urdu or Arabizi in English letters, tap To English, and get clear, natural English right where you're typing: in chat apps, email, social media and every other app.

WHAT YOU CAN DO
• To English: your language in English letters becomes natural English
• Fix grammar, improve, rephrase, summarise or make it longer
• 11 tones: formal, friendly, confident, romantic, even a pick-up line
• Write for a situation: "sick tmrw cant come" becomes a polite leave request
• Got a message you can't follow? Copy it, then Simplify it, Translate it into your language, or get 3 ready replies
• Spots mistakes when you finish a sentence, and learns your own words
• Emoji, quick tools and colours that match your iPhone

USE YOUR OWN AI KEY
Add a free Google Gemini key, or your ChatGPT key, and pay Google or OpenAI directly. It's our lowest-price plan. Key Brain shows you step by step how to get a free key in two minutes.

PRIVATE BY DESIGN
• Text is sent to the AI only when you tap a tool
• Your AI key stays in your iPhone's Keychain
• Words the keyboard learns stay on your iPhone
• Full Access is only needed for the AI tools; typing works without it

SUBSCRIPTIONS
Key Brain Pro and the Own Key plan are auto-renewing subscriptions. Payment is charged to your Apple Account at confirmation of purchase. A subscription renews automatically unless it is cancelled at least 24 hours before the end of the current period. You can manage or cancel it in your Apple Account settings.

Terms of Use: {TERMS}
Privacy Policy: {PRIVACY}""")

C["English (US)"] = dict(
promo="Fix grammar, rewrite, change the tone and translate, right inside your keyboard. Reply to any message in perfect English with one tap, in every app.",
desc=f"""Write better English in every app, right from your keyboard.

Key Brain puts AI writing tools inside your iPhone keyboard. Fix grammar, rewrite, change the tone or translate without copying text between apps: in chat apps, email, social media and everywhere else you type.

WHAT YOU CAN DO
• Fix grammar and spelling in one tap
• Improve, rephrase, summarize or make your text longer
• 11 tones: formal, friendly, confident, casual, romantic, even a pick-up line
• Write for a situation: type a few words and get a full leave request, apology, complaint or thank-you note
• Got a message you can't follow? Copy it, then Simplify it, Translate it, or get 3 ready replies
• To English: type Hinglish, Spanglish, Singlish or any language in English letters and get natural English
• Spots mistakes when you finish a sentence, and learns your own words
• Emoji, quick tools and colors that match your iPhone

USE YOUR OWN AI KEY
Add a free Google Gemini key, or your ChatGPT key, and pay Google or OpenAI directly. It's our lowest-price plan. Key Brain shows you step by step how to get a free key in two minutes.

PRIVATE BY DESIGN
• Text is sent to the AI only when you tap a tool
• Your AI key stays in your iPhone's Keychain
• Words the keyboard learns stay on your iPhone
• Full Access is only needed for the AI tools; typing works without it

SUBSCRIPTIONS
Key Brain Pro and the Own Key plan are auto-renewing subscriptions. Payment is charged to your Apple Account at confirmation of purchase. A subscription renews automatically unless it is canceled at least 24 hours before the end of the current period. You can manage or cancel it in your Apple Account settings.

Terms of Use: {TERMS}
Privacy Policy: {PRIVACY}""")

C["Arabic"] = dict(
promo="اكتب كما تتحدث، بالعربيزي أو بأي لغة بحروف إنجليزية، وأرسل إنجليزية واضحة وطبيعية بلمسة واحدة. يعمل في كل تطبيقات الدردشة والبريد.",
desc=f"""اكتب كما تتحدث، وأرسل إنجليزية مثالية.

Key Brain لوحة مفاتيح بالذكاء الاصطناعي لمن يفكّر بلغته. اكتب بالعربيزي (الفرانكو) أو بأي لغة بحروف إنجليزية، واضغط «إلى الإنجليزية»، لتحصل على إنجليزية واضحة وطبيعية في المكان الذي تكتب فيه: في تطبيقات الدردشة والبريد ووسائل التواصل وكل التطبيقات.

ماذا يمكنك أن تفعل
• إلى الإنجليزية: كلامك بحروف إنجليزية يصبح إنجليزية طبيعية
• تصحيح القواعد والإملاء، والتحسين، وإعادة الصياغة، والتلخيص، والإطالة
• 11 نبرة: رسمية، ودّية، واثقة، رومانسية، وحتى عبارة غزل
• الكتابة حسب الموقف: «مريض بكرة ما أقدر أجي» تصبح طلب إجازة مهذبًا
• وصلتك رسالة صعبة الفهم؟ انسخها ثم بسّطها، أو ترجمها إلى لغتك، أو احصل على 3 ردود جاهزة
• ينبّهك إلى الأخطاء عند نهاية الجملة، ويتعلّم كلماتك الخاصة
• رموز تعبيرية وأدوات سريعة وألوان تناسب الـ iPhone

استخدم مفتاح الذكاء الاصطناعي الخاص بك
أضف مفتاح Google Gemini مجانيًا أو مفتاح ChatGPT، وادفع لـ Google أو OpenAI مباشرة. إنها خطتنا الأقل سعرًا، ويرشدك Key Brain خطوة بخطوة للحصول على مفتاح مجاني في دقيقتين.

الخصوصية أولًا
• لا يُرسل النص إلى الذكاء الاصطناعي إلا عندما تضغط على أداة
• يبقى مفتاحك في سلسلة مفاتيح الـ iPhone
• الكلمات التي تتعلّمها لوحة المفاتيح تبقى على جهازك
• الوصول الكامل مطلوب لأدوات الذكاء الاصطناعي فقط، والكتابة تعمل من دونه

الاشتراكات
Key Brain Pro وخطة Own Key اشتراكان يتجددان تلقائيًا. يُخصم المبلغ من حساب Apple عند تأكيد الشراء، ويتجدد الاشتراك تلقائيًا ما لم يُلغَ قبل 24 ساعة على الأقل من نهاية الفترة الحالية. يمكنك إدارة الاشتراك أو إلغاؤه من إعدادات حساب Apple.

شروط الاستخدام: {TERMS}
سياسة الخصوصية: {PRIVACY}""")

ES_DESC = """Escribe como hablas. Envía un inglés perfecto.

Key Brain es un teclado con IA para quienes piensan en su propio idioma. Escribe en spanglish o en cualquier idioma con letras latinas, toca «Al inglés» y obtén un inglés claro y natural justo donde escribes: en apps de chat, correo, redes sociales y cualquier otra app.

QUÉ PUEDES HACER
• Al inglés: lo que escribes se convierte en inglés natural
• Corrige gramática y ortografía, mejora, reformula, resume o alarga tu texto
• 11 tonos: formal, amable, seguro, romántico y hasta una frase para ligar
• Escribir según la situación: «enfermo mañana no puedo ir» se convierte en una petición de permiso educada
• ¿Recibiste un mensaje que no entiendes? Cópialo y simplifícalo, tradúcelo a tu idioma u obtén 3 respuestas listas
• Detecta errores al terminar cada frase y aprende tus propias palabras
• Emojis, herramientas rápidas y colores que combinan con tu iPhone

USA TU PROPIA CLAVE DE IA
Añade una clave gratis de Google Gemini o tu clave de ChatGPT y paga directamente a Google u OpenAI. Es nuestro plan más económico. Key Brain te guía paso a paso para conseguir una clave gratis en dos minutos.

PRIVACIDAD ANTE TODO
• El texto solo se envía a la IA cuando tocas una herramienta
• Tu clave se guarda en el llavero de tu iPhone
• Las palabras que aprende el teclado se quedan en tu iPhone
• El acceso completo solo es necesario para las herramientas de IA; escribir funciona sin él

SUSCRIPCIONES
Key Brain Pro y el plan Own Key son suscripciones de renovación automática. El pago se carga a tu cuenta de Apple al confirmar la compra. La suscripción se renueva automáticamente salvo que la canceles al menos 24 horas antes de que termine el periodo actual. Puedes gestionarla o cancelarla en los ajustes de tu cuenta de Apple.

Condiciones de uso: {TERMS}
Política de privacidad: {PRIVACY}"""

C["Spanish (Mexico)"] = dict(
promo="Escribe como hablas, incluso en spanglish, y envía un inglés claro y natural con un toque. Corrige, traduce y cambia el tono en cualquier app.",
desc=ES_DESC.format(TERMS=TERMS, PRIVACY=PRIVACY))
C["Spanish (Spain)"] = dict(
promo="Escribe como hablas y envía un inglés claro y natural con un toque. Corrige, traduce y cambia el tono de tus mensajes en cualquier app.",
desc=ES_DESC.format(TERMS=TERMS, PRIVACY=PRIVACY))

C["French"] = dict(
promo="Écrivez comme vous parlez et envoyez un anglais clair et naturel d’un seul geste. Corrigez, traduisez et changez le ton de vos messages dans toutes les apps.",
desc=f"""Écrivez comme vous parlez. Envoyez un anglais parfait.

Key Brain est un clavier IA pour celles et ceux qui pensent dans leur langue. Tapez en franglais ou dans n’importe quelle langue en lettres latines, touchez « Vers l’anglais » et obtenez un anglais clair et naturel là où vous écrivez : messageries, e-mail, réseaux sociaux et toutes les autres apps.

CE QUE VOUS POUVEZ FAIRE
• Vers l’anglais : ce que vous tapez devient un anglais naturel
• Corriger la grammaire et l’orthographe, améliorer, reformuler, résumer ou allonger
• 11 tons : formel, amical, confiant, romantique, et même une phrase de drague
• Écrire selon la situation : « malade demain pas dispo » devient une demande de congé polie
• Un message difficile à comprendre ? Copiez-le, puis simplifiez-le, traduisez-le dans votre langue ou obtenez 3 réponses prêtes
• Repère les fautes à la fin de chaque phrase et apprend vos propres mots
• Emoji, outils rapides et couleurs assortis à votre iPhone

UTILISEZ VOTRE PROPRE CLÉ D’IA
Ajoutez une clé Google Gemini gratuite ou votre clé ChatGPT et payez directement Google ou OpenAI. C’est notre offre la moins chère. Key Brain vous guide pas à pas pour obtenir une clé gratuite en deux minutes.

LA CONFIDENTIALITÉ D’ABORD
• Le texte n’est envoyé à l’IA que lorsque vous touchez un outil
• Votre clé reste dans le trousseau de votre iPhone
• Les mots appris par le clavier restent sur votre iPhone
• L’accès complet n’est nécessaire que pour les outils d’IA ; la saisie fonctionne sans

ABONNEMENTS
Key Brain Pro et l’offre Own Key sont des abonnements à renouvellement automatique. Le paiement est débité de votre compte Apple à la confirmation de l’achat. L’abonnement se renouvelle automatiquement sauf annulation au moins 24 heures avant la fin de la période en cours. Vous pouvez le gérer ou l’annuler dans les réglages de votre compte Apple.

Conditions d’utilisation : {TERMS}
Politique de confidentialité : {PRIVACY}""")

C["Japanese"] = dict(
promo="話すように入力するだけで、自然な英語にワンタップで変換。文法チェック、言い換え、翻訳、トーン変更まで、すべてのアプリでキーボードから使えます。",
desc=f"""話すように入力。完璧な英語で送信。

Key Brainは、自分の言葉で考える人のためのAIキーボードです。ローマ字や日本語で入力して「英語へ」をタップするだけで、入力しているその場で自然でわかりやすい英語に。チャット、メール、SNSなど、すべてのアプリで使えます。

できること
・英語へ：入力した文章が自然な英語に
・文法とスペルの修正、改善、言い換え、要約、文章を長くする
・11のトーン：フォーマル、フレンドリー、自信、ロマンチック、口説き文句まで
・場面に合わせて作成：「明日 体調悪い 休む」が丁寧な休暇申請メールに
・わからないメッセージは、コピーして「やさしく」「翻訳」、またはすぐ使える返信を3つ提案
・文の終わりでミスを見つけ、あなたがよく使う単語を学習
・絵文字、クイックツール、iPhoneに合うカラー

自分のAIキーも使える
無料のGoogle Geminiキーや、ChatGPTのキーを追加して、GoogleやOpenAIに直接支払えます。いちばんお得なプランです。無料キーの取得方法も2分でわかるように案内します。

プライバシー重視
・テキストがAIに送られるのは、ツールをタップしたときだけ
・AIキーはiPhoneのキーチェーンに保存
・キーボードが学習した単語はiPhoneの中だけに保存
・フルアクセスはAIツールにのみ必要で、入力はなしでも使えます

サブスクリプション
Key Brain ProとOwn Keyプランは自動更新のサブスクリプションです。購入の確認時にApple Accountに請求されます。現在の期間が終了する24時間前までにキャンセルしない限り、自動的に更新されます。管理とキャンセルはApple Accountの設定から行えます。

利用規約：{TERMS}
プライバシーポリシー：{PRIVACY}""")

ok = True
for lang, f in C.items():
    p, d = len(f["promo"]), len(f["desc"])
    flag = "" if p <= 170 and d <= 4000 else "  <-- OVER"
    ok &= not flag
    print(f"{lang:18} promo {p:3}/170   description {d:4}/4000{flag}")
pathlib.Path("copy.json").write_text(json.dumps(C, ensure_ascii=False, indent=1))
print("all within limits" if ok else "FIX NEEDED")
