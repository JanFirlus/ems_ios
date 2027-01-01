#!/usr/bin/env python3
"""Erzeugt EMSCore/Sources/EMSCore/Models/Models.generated.swift aus den
@Serializable-Datenklassen der Android-App (ems-android, data/*.kt).

Aufruf:  python3 tools/gen_models.py ../ems-android

Zuletzt erzeugt aus ems-android fdb622d (13.12.2026). Neuere Stände bringen weitere Felder mit.
tools/models_extra.kt ergänzt, was die Android-App (noch) nicht kennt: neue Klassen und zusätzliche
Felder bekannter Klassen. Kennt Android ein Feld inzwischen selbst, gilt dessen Fassung.

Regeln wie kotlinx.serialization in EmsApi.kt:
- Feldnamen camelCase -> JSON snake_case (JsonNamingStrategy.SnakeCase), @SerialName gewinnt
- fehlende Felder -> Default, unbekannte Felder werden ignoriert
- null bei Feldern mit Default und nicht-optionalem Typ -> Default (coerceInputValues)
- beim Senden werden nil-Felder weggelassen (explicitNulls = false)
"""
import re
import sys
from pathlib import Path

FILES = ["Models.kt", "Heating.kt", "Departures.kt", "Grid14a.kt", "Help.kt", "PriceControl.kt",
         "EnergySankey.kt", "Demo.kt"]

# Ergänzungen der iOS-App, neben diesem Skript
EXTRA = "models_extra.kt"

# Swift-Namen, die mit Frameworks kollidieren würden
RENAME = {"Dispatch": "DispatchWindow"}

SWIFT_KEYWORDS = {"default", "case", "class", "struct", "enum", "protocol", "extension", "func", "import",
                  "in", "is", "let", "var", "return", "self", "Self", "static", "subscript", "super",
                  "switch", "where", "while", "repeat", "operator", "init", "internal", "private", "public"}


def snake(name: str) -> str:
    # kotlinx JsonNamingStrategy.SnakeCase: Großbuchstabe -> _klein; Ziffern bleiben am Wort
    out = []
    for i, ch in enumerate(name):
        if ch.isupper():
            if i > 0:
                out.append("_")
            out.append(ch.lower())
        else:
            out.append(ch)
    return "".join(out)


def strip_comments(s: str) -> str:
    s = re.sub(r"/\*.*?\*/", "", s, flags=re.S)
    s = re.sub(r"//[^\n]*", "", s)
    return s


def split_top(s: str, sep=","):
    parts, depth, cur = [], 0, ""
    for ch in s:
        if ch in "(<[":
            depth += 1
        elif ch in ")>]":
            depth -= 1
        if ch == sep and depth == 0:
            parts.append(cur)
            cur = ""
        else:
            cur += ch
    if cur.strip():
        parts.append(cur)
    return [p.strip() for p in parts if p.strip()]


def swift_type(t: str) -> str:
    t = t.strip().replace("kotlinx.serialization.json.", "")
    opt = t.endswith("?")
    if opt:
        t = t[:-1]
    m = re.fullmatch(r"List<(.+)>", t)
    if m:
        r = "[" + swift_type(m.group(1)) + "]"
    else:
        m = re.fullmatch(r"Map<String,\s*(.+)>", t)
        if m:
            r = "[String: " + swift_type(m.group(1)) + "]"
        else:
            r = {
                "String": "String", "Int": "Int", "Long": "Int", "Double": "Double", "Float": "Double",
                "Boolean": "Bool", "JsonObject": "JSONObject", "JsonArray": "[JSONValue]",
                "JsonElement": "JSONValue",
            }.get(t, RENAME.get(t, t))
    return r + ("?" if opt else "")


def swift_default(d: str, fields):
    d = d.strip()
    if d == "null":
        return "nil"
    if d in ("emptyList()",):
        return "[]"
    if d in ("emptyMap()", "JsonObject(emptyMap())"):
        return "[:]"
    if re.fullmatch(r"\d+( \* \d+)+", d):
        return d
    if re.fullmatch(r"-?\d+(\.\d+)?", d) or d in ("true", "false") or d.startswith('"'):
        return d
    m = re.fullmatch(r"(\w+)\(\)", d)
    if m:
        return RENAME.get(m.group(1), m.group(1)) + "()"
    if d in fields:
        return ("FIELD", d)
    raise ValueError(f"Default nicht übersetzbar: {d}")


def parse_classes(text: str):
    classes = []
    for m in re.finditer(r"@Serializable\s*(?:/\*\*.*?\*/\s*)?data class (\w+)\(", text, flags=re.S):
        name = m.group(1)
        i = m.end()
        depth = 1
        j = i
        while depth:
            if text[j] == "(":
                depth += 1
            elif text[j] == ")":
                depth -= 1
            j += 1
        body = strip_comments(text[i:j - 1])
        params = []
        for p in split_top(body):
            serial = None
            sm = re.match(r'@SerialName\("([^"]+)"\)\s*', p)
            if sm:
                serial = sm.group(1)
                p = p[sm.end():]
            pm = re.fullmatch(r"val\s+(\w+)\s*:\s*(.+?)(?:\s*=\s*(.+))?", p, flags=re.S)
            if not pm:
                raise ValueError(f"{name}: Parameter nicht verstanden: {p}")
            params.append({"name": pm.group(1), "type": pm.group(2).strip(), "default": pm.group(3),
                           "json": serial or snake(pm.group(1))})
        classes.append((RENAME.get(name, name), params))
    return classes


def ident(n):
    return f"`{n}`" if n in SWIFT_KEYWORDS else n


def gen_struct(name, params):
    names = [p["name"] for p in params]
    lines = [f"public struct {name}: Codable, Equatable, Sendable {{"]
    for p in params:
        lines.append(f"    public var {ident(p['name'])}: {swift_type(p['type'])}")
    lines.append("")
    # memberwise init
    args, assigns = [], []
    for p in params:
        st = swift_type(p["type"])
        if p["default"] is None:
            args.append(f"{p['name']}: {st}")
            assigns.append(f"        self.{p['name']} = {ident(p['name'])}")
        else:
            d = swift_default(p["default"], names)
            if isinstance(d, tuple):
                args.append(f"{p['name']}: {st}? = nil")
                assigns.append(f"        self.{p['name']} = {ident(p['name'])} ?? {d[1]}")
            else:
                args.append(f"{p['name']}: {st} = {d}")
                assigns.append(f"        self.{p['name']} = {ident(p['name'])}")
    if len(args) <= 2:
        lines.append(f"    public init({', '.join(args)}) {{")
    else:
        lines.append("    public init(")
        lines.append(",\n".join("        " + a for a in args))
        lines.append("    ) {")
    lines += assigns
    lines.append("    }")
    lines.append("")
    lines.append("    enum CodingKeys: String, CodingKey {")
    for p in params:
        lines.append(f"        case {ident(p['name'])} = \"{p['json']}\"")
    lines.append("    }")
    lines.append("")
    lines.append("    public init(from decoder: Decoder) throws {")
    lines.append("        let c = try decoder.container(keyedBy: CodingKeys.self)")
    for p in params:
        n = p["name"]
        st = swift_type(p["type"])
        base = st[:-1] if st.endswith("?") else st
        key = f".{ident(n)}" if n not in SWIFT_KEYWORDS else f".`{n}`"
        if p["default"] is None:
            if st.endswith("?"):
                lines.append(f"        self.{n} = try c.decodeIfPresent({base}.self, forKey: {key})")
            else:
                lines.append(f"        self.{n} = try c.decode({base}.self, forKey: {key})")
            continue
        d = swift_default(p["default"], names)
        dv = d[1] if isinstance(d, tuple) else d
        if st.endswith("?") and dv != "nil":
            # optional mit Nicht-null-Default: fehlt -> Default, explizit null -> nil
            lines.append(f"        self.{n} = try c.contains({key}) ? c.decodeIfPresent({base}.self, forKey: {key}) : {dv}")
        elif st.endswith("?"):
            lines.append(f"        self.{n} = try c.decodeIfPresent({base}.self, forKey: {key})")
        else:
            lines.append(f"        self.{n} = try c.decodeIfPresent({base}.self, forKey: {key}) ?? {dv}")
    lines.append("    }")
    lines.append("}")
    return "\n".join(lines)


def main():
    root = Path(sys.argv[1]) / "app/src/main/java/de/firlus/ems/data"
    out = Path(__file__).resolve().parent.parent / "EMSCore/Sources/EMSCore/Models/Models.generated.swift"
    extra = dict(parse_classes((Path(__file__).resolve().parent / EXTRA).read_text()))
    chunks = []
    seen = set()
    for f in FILES:
        for name, params in parse_classes((root / f).read_text()):
            if name in seen:
                continue
            seen.add(name)
            known = {p["name"] for p in params}
            params += [p for p in extra.get(name, []) if p["name"] not in known]
            chunks.append(f"// {f}\n" + gen_struct(name, params))
    chunks += [f"// {EXTRA}\n" + gen_struct(name, params) for name, params in extra.items() if name not in seen]
    header = ("// GENERIERT von tools/gen_models.py aus ems-android (data/*.kt) - nicht von Hand ändern.\n"
              "// Neu erzeugen: python3 tools/gen_models.py ../ems-android\n\n"
              "import Foundation\n\n")
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(header + "\n\n".join(chunks) + "\n")
    print(f"{len(chunks)} Typen -> {out}")


if __name__ == "__main__":
    main()
