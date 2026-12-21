"""Helpers for turning an ingredient list printed on a label into rows of our reference list."""
import re

from .models import Ingredient

# Non-sugar sweeteners by INS number (acesulfame, aspartame, cyclamate, saccharin, sucralose,
# thaumatin, neohesperidine, steviol glycosides, neotame, advantame). Sugar alcohols are not counted.
NSS_CODES = {"950", "951", "952", "954", "955", "957", "959", "960", "961", "962", "969"}
NSS_NAMES = re.compile(r"acesulfame|aspartame|cyclamate|saccharin|sucralose|stevi|neotame|advantame|"
                       r"thaumatin|neohesperidin")

# Other ways labels write an ingredient in our list. Only exact names: a plain "flour" is not maida.
ALIASES = {
    "iodised salt": ("salt", "iodized salt"),
    "spices & condiments": ("spices", "condiments", "spices and condiments"),
    "cocoa solids": ("cocoa powder",),
    "peanuts": ("peanut",),
}

# "INS 330", "INS-150d", "E330". The lookbehind skips "Vitamin E 100".
CODE = re.compile(r"(?<!vitamin )\b(?:ins|e)[\s.\-]*(\d{3,4}[a-z]?)\b")


def find_codes(text: str) -> set[str]:
    return set(CODE.findall(text.lower()))


def has_sweetener(text: str) -> bool:
    """True if a label entry names a non-sugar sweetener, anywhere in it (brackets included)."""
    low = text.lower()
    if NSS_NAMES.search(low):
        return True
    codes = find_codes(low)
    if "sweetener" in low:  # labels often write "Sweeteners (950, 955)" or "INS 950, 955"
        codes |= set(re.findall(r"\b(\d{3})[a-z]?\b", low))
    return any(c.rstrip("abcd") in NSS_CODES for c in codes)


def _plain(name: str) -> str:
    """Lower case, without bracketed parts or percentages: 'Sugar (20%)' -> 'sugar'."""
    low = name.lower()
    while True:
        shorter = re.sub(r"[(\[{][^()\[\]{}]*[)\]}]", " ", low)
        if shorter == low:
            break
        low = shorter
    low = re.sub(r"\d+(\.\d+)?\s*%", " ", low)
    return re.sub(r"\s+", " ", low).strip(" .:*-")


def _names(i: Ingredient) -> set[str]:
    """'Refined wheat flour (maida)' is also 'refined wheat flour' and 'maida'."""
    full = i.name.lower()
    return {full, _plain(full), *re.findall(r"\(([^)]+)\)", full), *ALIASES.get(full, ())}



def split_ingredients(text: str, max_items: int = 40) -> list[str]:
    """Split on commas, but not commas inside brackets: 'Flour (wheat, salt), Sugar' -> 2 items."""
    parts, depth, current = [], 0, ""
    for ch in text.replace("\n", " "):
        if ch in "([{":
            depth += 1
        elif ch in ")]}":
            depth = max(0, depth - 1)
        if ch in ",;" and depth == 0:
            parts.append(current)
            current = ""
        else:
            current += ch
    parts.append(current)
    cleaned = [re.sub(r"\s+", " ", p).strip(" .:*") for p in parts]
    return [p for p in cleaned if p][:max_items]


def match_ingredient(known: list[Ingredient], text: str) -> Ingredient | None:
    """Find an ingredient in our reference list by exact INS/E code or exact name.
    Returns None when unsure, so the app shows the label's own words instead of a guess."""
    codes = find_codes(text)
    found = None
    if len(codes) == 1:
        code = codes.pop()
        found = next((i for i in known if i.ins_code and code in find_codes(i.ins_code)), None)
    elif not codes:
        wanted = _plain(text)
        found = next((i for i in known if wanted in _names(i)), None)
    # Never replace an entry that mentions a sweetener with a non-sweetener: the text would be lost.
    if found and has_sweetener(text) and not found.is_nss:
        return None
    return found
