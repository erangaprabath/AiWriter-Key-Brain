# Localized App Store Connect subscription metadata, from the owner's English
# wording. Display name max 30, description max 45.
import json, pathlib

S = {
 "English (U.K.) and English (US)": {
   "Pro monthly": ("Key Brain Pro Monthly", "Unlock every AI writing tool and tone"),
   "Pro yearly":  ("Key Brain Pro Yearly",  "Unlock every AI writing tool and tone"),
   "Own Key":     ("Own Key",               "All tools with your own Gemini or ChatGPT key"),
 },
 "Arabic": {
   "Pro monthly": ("Key Brain Pro شهري", "كل أدوات ونبرات الكتابة بالذكاء الاصطناعي"),
   "Pro yearly":  ("Key Brain Pro سنوي", "كل أدوات ونبرات الكتابة بالذكاء الاصطناعي"),
   "Own Key":     ("Own Key",            "كل الأدوات بمفتاح Gemini أو ChatGPT الخاص بك"),
 },
 "Spanish (Mexico) and Spanish (Spain)": {
   "Pro monthly": ("Key Brain Pro mensual", "Desbloquea todas las herramientas y tonos IA"),
   "Pro yearly":  ("Key Brain Pro anual",   "Desbloquea todas las herramientas y tonos IA"),
   "Own Key":     ("Own Key",               "Todo con tu propia clave de Gemini o ChatGPT"),
 },
 "French": {
   "Pro monthly": ("Key Brain Pro mensuel", "Tous les outils et tons d’écriture IA"),
   "Pro yearly":  ("Key Brain Pro annuel",  "Tous les outils et tons d’écriture IA"),
   "Own Key":     ("Own Key",               "Tout avec votre propre clé Gemini ou ChatGPT"),
 },
 "Japanese": {
   "Pro monthly": ("Key Brain Pro 月額", "すべてのAIライティングツールとトーンが使える"),
   "Pro yearly":  ("Key Brain Pro 年額", "すべてのAIライティングツールとトーンが使える"),
   "Own Key":     ("Own Key",            "自分のGemini・ChatGPTキーで全ツールを使える"),
 },
}
ok = True
for lang, plans in S.items():
    for plan, (name, desc) in plans.items():
        bad = len(name) > 30 or len(desc) > 45
        ok &= not bad
        print(f"{lang[:16]:16} {plan:12} name {len(name):2}/30  desc {len(desc):2}/45{'  <-- OVER' if bad else ''}")
pathlib.Path("subscriptions.json").write_text(json.dumps(S, ensure_ascii=False, indent=1))
print("all within limits" if ok else "FIX NEEDED")
