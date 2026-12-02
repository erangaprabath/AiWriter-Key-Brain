"""Builds the keyboard's next-letter model: KeyboardUI/LetterModelData.swift.

For each typing language, a table of how likely each letter a-z is to come
next, given up to two letters before it in the same word (^ = word start):
P(x | a, b), mixed from trigram, bigram and single-letter counts, stored as
round(-ln P * 20) in one byte (27 * 27 * 26 bytes), base64 in Swift.

The keyboard uses it only for taps near the edge of a key or between keys
(see KeyTouchSurface.swift): a tap between e and r after "th" types e.

usage:  python3 -I Scripts/letter_model/build_letter_model.py [--simulate]
"""
import base64, math, os, random, sys, unicodedata

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import words as W  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(ROOT, "KeyboardUI", "LetterModelData.swift")
LETTERS = "abcdefghijklmnopqrstuvwxyz"
SCALE = 20.0


def clean(word):
    word = unicodedata.normalize("NFKD", word.lower())
    word = "".join(c for c in word if c in LETTERS)
    return word


def zipf(ranked, scale=1e6, offset=1):
    return [(w, scale / (i + offset)) for i, w in enumerate(ranked)]


def dictionary_words():
    path = "/usr/share/dict/words"
    if not os.path.exists(path):
        return []
    return [w for w in open(path).read().split() if w.islower()]


def corpus(language):
    english = zipf(W.ENGLISH) + zipf(W.CHAT, offset=120)
    dict_words = [(w, 2.0) for w in dictionary_words()]
    if language == "english":
        return english + dict_words
    if language == "mixed":   # romanized South Asian / Arabic / Japanese + English
        return english + zipf(W.ROMANIZED, offset=60) + dict_words
    own = W.SPANISH if language == "spanish" else W.FRENCH
    return zipf(own) + [(w, c * 0.3) for w, c in english] + [(w, 0.5) for w, _ in dict_words]


def build(language):
    tri = [[[0.0] * 26 for _ in range(27)] for _ in range(27)]
    bi = [[0.0] * 26 for _ in range(27)]
    uni = [1.0] * 26   # add-one smoothing
    for raw, weight in corpus(language):
        word = clean(raw)
        if not word:
            continue
        idx = [0, 0] + [LETTERS.index(c) + 1 for c in word]
        for i in range(len(word)):
            a, b, x = idx[i], idx[i + 1], idx[i + 2] - 1
            tri[a][b][x] += weight
            bi[b][x] += weight
            uni[x] += weight
    uni_total = sum(uni)
    table = bytearray()
    for a in range(27):
        for b in range(27):
            t_total, b_total = sum(tri[a][b]), sum(bi[b])
            for x in range(26):
                p_uni = uni[x] / uni_total
                p_bi = bi[b][x] / b_total if b_total else p_uni
                if t_total:
                    p = 0.70 * tri[a][b][x] / t_total + 0.22 * p_bi + 0.08 * p_uni
                else:
                    p = 0.75 * p_bi + 0.25 * p_uni
                table.append(min(255, round(-math.log(p) * SCALE)))
    return bytes(table)


# ---- Simulation: noisy taps on the real key layout ------------------------

def layout(width=394.0, key_h=42.0, gap=6.0, row_gap=11.0):
    rows = [(list("qwertyuiop"), 0, [1] * 10),
            (list("asdfghjkl"), 0.5, [1] * 9),
            (["shift"] + list("zxcvbnm") + ["delete"], 0, [1.35] + [1] * 7 + [1.35])]
    keys = {}
    for r, (names, inset, weights) in enumerate(rows):
        unit = (width - (len(names) - 1) * gap) / (sum(weights) + inset * 2)
        x = unit * inset
        y = r * (key_h + row_gap)
        for name, w in zip(names, weights):
            keys[name] = (x, y, unit * w, key_h)
            x += unit * w + gap
    return keys


def resolve(point, keys, table, context, lam):
    px, py = point
    def dist(v, lo, hi):
        return lo - v if v < lo else (v - hi if v > hi else 0)
    row_y = min(keys.values(), key=lambda k: dist(py, k[1], k[1] + k[3]))[1]
    nearest = min((n for n, k in keys.items() if k[1] == row_y),
                  key=lambda n: dist(px, keys[n][0], keys[n][0] + keys[n][2]))
    if table is None or nearest not in LETTERS:
        return nearest
    x, y, w, h = keys[nearest]
    if x + w * 0.22 <= px <= x + w * 0.78 and y + h * 0.2 <= py <= y + h * 0.8:
        return nearest
    a, b = context
    best, best_score = nearest, -1e9
    for name, (kx, ky, kw, kh) in keys.items():
        if name not in LETTERS:
            continue
        cx, cy = kx + kw / 2, ky + kh / 2
        if abs(cx - px) > 1.6 * w or abs(cy - py) > 1.6 * h:
            continue
        sx, sy = 0.5 * w, 0.5 * h
        touch = -((px - cx) ** 2 / (2 * sx * sx) + (py - cy) ** 2 / (2 * sy * sy))
        q = table[(a * 27 + b) * 26 + LETTERS.index(name)]
        score = touch + lam * max(-q / SCALE, -8.0)
        if score > best_score:
            best, best_score = name, score
    return best


TEST = """
hey are we still meeting tomorrow morning can you share the link please
thanks for the update i will send the report by tonight
sorry i am running late see you at the office in ten minutes
what time is the meeting today i think we should move it to friday
mama heta office yanawa oya heta office eke use karana main device okkoma aragena enna
kal main office nahi aa sakta meeting online karte hain
"""


def simulate(tables, sigma_frac, lams, trials=40, seed=7):
    keys = layout()
    rng = random.Random(seed)
    words = [clean(w) for w in TEST.split()]
    results = {}
    for name, table in tables:
        for lam in ([0.0] if table is None else lams):
            rng.seed(seed)
            errors = harmed = total = 0
            for _ in range(trials):
                for word in words:
                    for i, ch in enumerate(word):
                        x, y, w, h = keys[ch]
                        point = (rng.gauss(x + w / 2, sigma_frac * w), rng.gauss(y + h / 2 + 2, sigma_frac * h))
                        prev = [0, 0] + [LETTERS.index(c) + 1 for c in word[:i]]
                        got = resolve(point, keys, table, (prev[-2], prev[-1]), lam)
                        base = resolve(point, keys, None, (0, 0), 0)
                        total += 1
                        errors += got != ch
                        harmed += base == ch and got != ch
            results[(name, lam)] = (errors / total, harmed / total)
    return results


def main():
    languages = ["english", "mixed", "spanish", "french"]
    tables = {lang: build(lang) for lang in languages}
    with open(OUT, "w") as f:
        f.write("//\n//  LetterModelData.swift\n//  KeyboardUI (shared)\n//\n")
        f.write("//  Generated by Scripts/letter_model/build_letter_model.py: do not edit.\n")
        f.write("//  Next-letter tables (27 x 27 x 26 bytes, -ln P x 20), base64.\n//\n\n")
        f.write("enum LetterModelData {\n")
        for lang in languages:
            f.write(f"    static let {lang} = \"{base64.b64encode(tables[lang]).decode()}\"\n")
        f.write("}\n")
    print("wrote", OUT, {k: len(v) for k, v in tables.items()})

    if "--simulate" in sys.argv:
        for sigma in (0.2, 0.3, 0.4):
            res = simulate([("off", None), ("mixed", tables["mixed"])], sigma, [0.4, 0.6, 0.8, 1.0])
            line = ", ".join(f"{n}{'' if l == 0 else f' λ={l}'}: {e * 100:.1f}% wrong"
                             + ("" if n == "off" else f" ({h * 100:.2f}% made worse)")
                             for (n, l), (e, h) in res.items())
            print(f"tap spread {sigma:.1f} key: {line}")


if __name__ == "__main__":
    main()
