"""Ingredient matching and sweetener detection."""
import pytest

from app import seed_data
from app.ingredients import has_sweetener, match_ingredient
from app.models import Ingredient

KNOWN = [Ingredient(name=i["name"], ins_code=i["ins"], is_nss=i["nss"]) for i in seed_data.INGREDIENTS.values()]


@pytest.mark.parametrize("text,expected", [
    ("Refined wheat flour (maida)", "Refined wheat flour (maida)"),
    ("Maida", "Refined wheat flour (maida)"),
    ("Refined Wheat Flour (63%)", "Refined wheat flour (maida)"),
    ("Atta", "Whole wheat flour (atta)"),
    ("Salt", "Iodised salt"),
    ("Sugar (20%)", "Sugar"),
    ("E330", "Citric acid"),
    ("Colour (INS 150d)", "Sulphite ammonia caramel"),
    ("Sweetener (INS 955)", "Sucralose"),
    ("Flour", None),
    ("Wheat flour", None),
    ("Milk", None),
    ("INS 15", None),
    ("INS 33", None),
    ("Vitamin E 330 mcg", None),
    ("Raising agents (INS 500(ii), INS 503(ii))", None),  # two additives: don't pick one
    ("Sugar (with sucralose)", None),  # keep the text so the sweetener is still seen
])
def test_matching(text, expected):
    found = match_ingredient(KNOWN, text)
    assert (found.name if found else None) == expected


@pytest.mark.parametrize("text,expected", [
    ("Sucralose", True),
    ("Sweeteners (INS 950, INS 955)", True),
    ("Sweetener (955)", True),
    ("Acidity regulator (E330), E951", True),
    ("Steviol glycoside (INS 960a)", True),
    ("Sugar", False),
    ("Citric acid (INS 330)", False),
    ("Sweetener (INS 965)", False),  # maltitol is a sugar alcohol
    ("Vitamin E 950 mcg", False),
])
def test_sweetener_detection(text, expected):
    assert has_sweetener(text) is expected
