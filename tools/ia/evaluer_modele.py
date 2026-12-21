"""Évalue un LLM pré-entraîné sur le jeu de test de catégorisation SmartExpense AI.

Même prompt et même RAG (lexique) que l'application Flutter (lib/ml/category_ai.dart),
pour mesurer sur PC exactement ce que fera le téléphone.

Le modèle tourne dans un serveur local compatible OpenAI, au choix :
  - LM Studio   : onglet « Developer » > Start server  -> http://localhost:1234/v1
  - llama.cpp   : llama-server -m Qwen3.5-4B-Q4_K_M.gguf -> http://localhost:8080/v1
  - Ollama      : ollama serve                           -> http://localhost:11434/v1

Utilisation (Python 3.9+, aucune bibliothèque à installer) :
  python evaluer_modele.py --url http://localhost:1234/v1 --model qwen3.5-4b
  python evaluer_modele.py --url ... --model ... --sans-rag      # comparer sans lexique
  python evaluer_modele.py --url ... --model ... --limite 20     # test rapide

Résultat : exactitude globale, par type (existante / nouvelle / inconnue),
temps moyen, et un fichier CSV des erreurs.
"""
import argparse, csv, json, re, sys, time, unicodedata, urllib.request
from pathlib import Path

ICI = Path(__file__).resolve().parent
LEXIQUE = ICI.parent.parent / "assets" / "ml" / "lexique_categories.json"
TEST = ICI / "jeu_de_test.json"
INCONNUE = "Catégorie inconnue"
CATEGORIES_APP = [
    "Alimentation", "Transport", "Études", "Loisirs & sorties", "Santé",
    "Logement & charges", "Téléphone & Internet", "Hygiène & soins", "Vêtements",
    "Abonnements numériques", "Équipement & réparation", "Frais administratifs",
    "Cadeaux & solidarité", "Autres",
]

# ------------------------------------------------------------------ RAG (lexique)
def norm(s):
    s = unicodedata.normalize("NFD", s.lower())
    s = "".join(c for c in s if unicodedata.category(c) != "Mn")
    return re.sub(r"\s+", " ", re.sub(r"[^a-z0-9 ]", " ", s)).strip()

class Lexique:
    def __init__(self, chemin):
        data = json.loads(Path(chemin).read_text(encoding="utf-8"))
        self.vagues = {norm(v) for v in data["descriptions_insuffisantes"]}
        self.termes, self.confusions = [], []
        for c in data["categories"]:
            for k in ("fr", "darija", "en", "marques_lieux"):
                for t in c[k]:
                    n = norm(t)
                    if len(n) >= 2:
                        self.termes.append((n, c["nom"]))
            for m in c["ne_pas_confondre"]:
                self.confusions.append((norm(m["terme"]), m["plutot"], m["raison"]))

    def est_vague(self, d):
        return norm(d) in self.vagues

    def chercher(self, d):
        texte = norm(d)
        par_cat, score = {}, {}
        for t, c in self.termes:
            if re.search(r"(?<![a-z0-9])" + re.escape(t) + r"(?![a-z0-9])", texte):
                par_cat.setdefault(c, [])
                if t not in par_cat[c]:
                    par_cat[c].append(t)
                score[c] = score.get(c, 0) + len(t)
        classees = sorted(score, key=lambda c: -score[c])[:3]
        mots = {w for w in texte.split() if len(w) > 3}
        notes = [f"« {t} » → {p} ({r})" for t, p, r in self.confusions if set(t.split()) & mots][:3]
        return classees, par_cat, notes

    def indices(self, d):
        classees, par_cat, notes = self.chercher(d)
        if not classees and not notes:
            return "Aucun indice dans le lexique."
        lignes = [f"- mots reconnus {', '.join('« %s »' % t for t in par_cat[c][:4])} → {c}" for c in classees]
        lignes += [f"- attention : {n}" for n in notes]
        return "\n".join(lignes)

# ------------------------------------------------------------------ Prompt (copie de category_ai.dart)
def prompt_systeme(categories):
    liste = "\n".join(f"- {c}" for c in categories)
    return f"""Classe une dépense d'étudiant au Maroc. Description en français, en darija en lettres latines (3 = ع, 7 = ح, 9 = ق) ou en anglais ; fautes possibles.

Catégories de l'utilisateur :
{liste}

Règles :
1. Si une catégorie de la liste convient, recopie son nom exact ("nouvelle": false).
2. Sinon, propose une catégorie courte et générale en français, ex. "Animaux", "Sport & fitness" ("nouvelle": true). Jamais "Autres" si le domaine est clair.
3. Description trop vague ("paiement", "achat") : "{INCONNUE}".
4. Objet offert à quelqu'un : cadeaux. Produit pour un animal : Animaux.

Exemples :
"tacos avec des amis" -> {{"categorie": "Alimentation", "nouvelle": false}}
"croquettes pour mon chat" -> {{"categorie": "Animaux", "nouvelle": true}}
"parfum offert à ma sœur" -> {{"categorie": "Cadeaux & solidarité", "nouvelle": false}}

Réponds uniquement en JSON."""

def prompt_utilisateur(description, indices):
    return f'Description : "{description}"\nIndices du lexique :\n{indices}'

SCHEMA = {
    "type": "json_schema",
    "json_schema": {
        "name": "categorie_depense",
        "schema": {
            "type": "object",
            "properties": {"categorie": {"type": "string", "maxLength": 40}, "nouvelle": {"type": "boolean"}},
            "required": ["categorie", "nouvelle"],
            "additionalProperties": False,
        },
    },
}

# ------------------------------------------------------------------ Lecture de la réponse (copie de interpret())
def cle(s):
    k = re.sub(r"[^a-z0-9]", "", norm(s.replace(" et ", " & ")))
    return k[:-1] if k.endswith("s") and len(k) > 4 else k

def interpreter(brut, categories):
    brut = re.sub(r"<think>.*?</think>", "", brut, flags=re.S)
    try:
        nom = str(json.loads(brut[brut.index("{"): brut.rindex("}") + 1]).get("categorie", "")).strip()
    except Exception:
        nom = re.sub(r'["{}]', "", brut).strip()
    if not nom or cle(nom) in (cle(INCONNUE), "inconnue"):
        return INCONNUE, "inconnue"
    for c in categories:
        if cle(c) == cle(nom):
            return c, "existante"
    return nom[:40], "nouvelle"

# ------------------------------------------------------------------ Appel du serveur local
def _requete(url, corps):
    req = urllib.request.Request(url.rstrip("/") + "/chat/completions",
                                 data=json.dumps(corps).encode("utf-8"),
                                 headers={"Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=300) as r:
        return json.loads(r.read())["choices"][0]["message"]

AVERTI = False

def appeler(url, modele, messages, schema=True):
    """Demande une réponse SANS réflexion (comme l'app : enableThinking: false).

    Plusieurs serveurs ignorent certains réglages : on les envoie tous.
    Si la réflexion reste active (réponse vide), on réessaie avec plus de
    jetons pour laisser le modèle finir de réfléchir puis répondre.
    """
    global AVERTI
    messages = [dict(m) for m in messages]
    # Qwen3 / Qwen3.5 : « /no_think » désactive la réflexion pour ce message.
    messages[-1]["content"] += "\n/no_think"
    corps = {
        "model": modele, "messages": messages, "temperature": 0, "max_tokens": 40,
        "chat_template_kwargs": {"enable_thinking": False},  # llama-server
        "enable_thinking": False,                             # certains serveurs
        "reasoning_effort": "none",                          # API OpenAI récente
    }
    if schema:
        corps["response_format"] = SCHEMA
    msg = _requete(url, corps)
    contenu = (msg.get("content") or "").strip()
    if contenu:
        return contenu
    # La réflexion n'a pas pu être coupée : on laisse le modèle aller au bout.
    if not AVERTI:
        print("  (info) le serveur garde la « réflexion » du modèle : réponses plus lentes. "
              "Dans LM Studio, désactive « Thinking » dans les réglages du modèle.")
        AVERTI = True
    corps["max_tokens"] = 2048
    msg = _requete(url, corps)
    return (msg.get("content") or "").strip()

def correspond(predit, attendu):
    return cle(predit) == cle(attendu)

def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--url", default="http://localhost:1234/v1")
    ap.add_argument("--model", default="qwen3.5-4b", help="nom du modèle dans le serveur")
    ap.add_argument("--sans-rag", action="store_true", help="n'envoie pas les indices du lexique")
    ap.add_argument("--sans-schema", action="store_true", help="si le serveur refuse response_format")
    ap.add_argument("--limite", type=int, default=0, help="n'évalue que les N premiers cas")
    args = ap.parse_args()

    lex = Lexique(LEXIQUE)
    cas = json.loads(TEST.read_text(encoding="utf-8"))["cas"]
    if args.limite:
        cas = cas[:: max(1, len(cas) // args.limite)][: args.limite]
    systeme = prompt_systeme(CATEGORIES_APP)

    ok, par_type, erreurs, durees = 0, {}, [], []
    for i, c in enumerate(cas, 1):
        d, attendu, typ = c["description"], c["attendu"], c["type"]
        t0 = time.time()
        if lex.est_vague(d):
            predit = INCONNUE
        else:
            indices = "Aucun indice (évaluation sans RAG)." if args.sans_rag else lex.indices(d)
            brut = appeler(args.url, args.model, [
                {"role": "system", "content": systeme},
                {"role": "user", "content": prompt_utilisateur(d, indices)},
            ], schema=not args.sans_schema)
            predit, _ = interpreter(brut, CATEGORIES_APP)
        durees.append(time.time() - t0)
        bon = correspond(predit, attendu)
        ok += bon
        b, n = par_type.get(typ, (0, 0))
        par_type[typ] = (b + bon, n + 1)
        if not bon:
            erreurs.append((d, attendu, predit))
        print(f"[{i:3}/{len(cas)}] {'OK ' if bon else 'ERR'} {d!r:45} -> {predit}" + ("" if bon else f"   (attendu : {attendu})"))

    print("\n================ RÉSULTAT ================")
    print(f"Modèle : {args.model}   RAG : {'non' if args.sans_rag else 'oui'}")
    print(f"Exactitude : {ok}/{len(cas)} = {ok / len(cas):.1%}")
    for typ, (b, n) in sorted(par_type.items()):
        print(f"  {typ:10} : {b}/{n} = {b / n:.1%}")
    print(f"Temps moyen par dépense : {sum(durees) / len(durees):.2f} s")
    print("Référence (simple recherche de mots dans le lexique) : 86,9 %")
    sortie = ICI / f"erreurs_{re.sub(r'[^A-Za-z0-9._-]', '_', args.model)}{'_sansrag' if args.sans_rag else ''}.csv"
    with open(sortie, "w", encoding="utf-8-sig", newline="") as f:
        w = csv.writer(f, delimiter=";")
        w.writerow(["description", "attendu", "predit"])
        w.writerows(erreurs)
    print(f"Erreurs détaillées : {sortie}")

if __name__ == "__main__":
    sys.exit(main())
