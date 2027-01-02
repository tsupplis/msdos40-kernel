"""Check the dependencies of the BDOS modules, from their EXTRN and PUBLIC lines. MASM ignores case."""
import re


def problems(root):
    """Modules use only the routines of modules that follow them in BDOS_MODULES, and declare nothing unused."""
    order = re.search(r"(?m)^BDOS_MODULES\s*=\s*(.*)", (root / "build.mk").read_text())[1].split()
    found = [f"{file.stem} is not in BDOS_MODULES" for file in sorted((root / "bdos").glob("*.asm"))
             if file.stem not in order]
    code = {name: source(root / f"bdos/{name}.asm") for name in order}
    owner = {symbol: name for name in order for symbol in declared(code[name], "public")}
    used = set(declared(source(root / "bdos/bdos.inc"), "extrn"))
    found += [f"{owner[symbol]} publishes {symbol}, which is not a routine" for symbol in owner
              if not re.search(rf"(?m)^\s*{symbol}(\s*:(?!\s*d[bwdqt]\b)|\s+proc\b)", code[owner[symbol]])]
    found += [f"{name} uses an interrupt other than those of DOS and the screen" for name in order
              if name != "entry" and re.search(r"\bint\s+(?!(10|16|21)h\b)", code[name])]
    for name in order:
        for symbol, kind in declared(code[name], "extrn").items():
            used.add(symbol)
            if symbol not in owner:
                found.append(f"{name} uses {symbol}, which no module provides")
            elif order.index(owner[symbol]) <= order.index(name):
                found.append(f"{name} uses {symbol} of {owner[symbol]}, which does not follow it")
            if kind != "near":
                found.append(f"{name} uses {symbol}, which is not a routine")
            if len(re.findall(rf"\b{symbol}\b", code[name])) < 2:
                found.append(f"{name} does not need {symbol}")
    found += [f"{owner[symbol]} publishes {symbol}, which nobody uses" for symbol in owner if symbol not in used]
    for program in "cpm86", "cpmbdos":
        if declared(source(root / program / f"{program}.asm"), "extrn"):
            found.append(f"{program} must take BDOS symbols from bdos.inc")
    return found


def source(file):
    return re.sub(r";.*", "", file.read_text()).lower()


def declared(text, directive):
    items = ",".join(re.findall(rf"(?m)^[ \t]*{directive}\s+(.*)", text)).split(",")
    return dict((item.strip().split(":") + [""])[:2] for item in items if item.strip())
