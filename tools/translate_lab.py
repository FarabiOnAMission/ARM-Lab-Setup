"""Translate the Keil ARMASM subset used in the lab handouts to GNU as."""

import json
import re
import sys
from pathlib import Path

DIRECTIVES = {
    "AREA", "ENTRY", "END", "EXPORT", "GLOBAL", "IMPORT", "EXTERN", "EQU",
    "ALIGN", "DCB", "DCW", "DCD", "DCQ", "DCWU", "DCDU", "DCQU", "SPACE",
    "%", "FILL", "PROC", "FUNCTION", "ENDP", "ENDFUNC", "THUMB", "CODE16",
    "ARM", "CODE32", "PRESERVE8", "REQUIRE8", "LTORG", "RN", "IF", "ELSE",
    "ELIF", "ENDIF",
}
# Directives that never take operands. In column 1 with more text after
# them, the word is a label (Keil treats column 1 as a label).
NO_OPERANDS = {"END", "ENTRY", "ENDP", "ENDFUNC", "THUMB", "CODE16", "ARM",
               "CODE32", "PRESERVE8", "REQUIRE8", "LTORG", "ELSE", "ENDIF"}
# Directives whose label names a value, not an address in the code.
NAMING = {"EQU", "RN"}

TOKEN = re.compile(r'''"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*'|;.*'''
                   r'''|\b(?:2_[01]+|8_[0-7]+)\b|(?<![\w)\]])&[0-9A-Fa-f]+\b'''
                   r'''|:(?:AND|OR|EOR|NOT|LAND|LOR|LNOT|SHL|SHR|MOD):''', re.I)
IDENTIFIER = r"[A-Za-z_.$][\w.$]*"
# Keil's word operators and their GNU as equivalents.
OPERATORS = {"AND": "&", "OR": "|", "EOR": "^", "NOT": "~", "LAND": "&&",
             "LOR": "||", "LNOT": "!", "SHL": "<<", "SHR": ">>", "MOD": "%"}


def normalize(token):
    if token.startswith(";"):
        return ""
    if token.startswith("2_"):
        return "0b" + token[2:]
    if token.startswith("8_"):
        return "0" + token[2:]
    if token.startswith("&"):
        return "0x" + token[1:]
    if token.startswith(":"):
        return f" {OPERATORS[token[1:-1].upper()]} "
    return token


def split_operands(operands):
    """Split on commas that are outside quotes, keeping expressions whole."""
    parts = re.findall(r'''(?:"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*'|[^,"'])+''', operands)
    return [part.strip() for part in parts if part.strip()]


def warn(path, number, message):
    print(f"{path}:{number}: warning: {message}", file=sys.stderr)


def translate(path, source):
    lines = [TOKEN.sub(lambda match: normalize(match[0]), line).rstrip()
             for line in source.splitlines()]
    if not any(re.match(r"\s*AREA\s", line, re.I) for line in lines):
        return source

    output = [".syntax unified", ".cpu cortex-m3", ".thumb",
              f".file 1 {json.dumps(str(path.resolve()))}"]
    section = None
    pending_entry = False
    has_entry = False
    has_end = False
    first_code = None
    # Reset_Handler goes straight on the entry instruction (not a trampoline),
    # so a debugger stopping at Reset_Handler shows the first line of the lab.
    has_entry_directive = any(re.match(r"\s*ENTRY\s*$", line, re.I) for line in lines)
    user_reset = any(re.match(r"Reset_Handler(:|\s|$)", line) for line in lines)
    reset_placed = user_reset

    for number, line in enumerate(lines, 1):
        if not line.strip():
            continue
        try:
            label, opcode, operands = parse_line(line)
            if label is None and not line[0].isspace():
                warn(path, number, f"{opcode} is in column 1; Keil reads column 1 as a label, so indent it")
            if opcode == "END":
                has_end = True
                break
            if opcode == "AREA":
                section, align = area_section(operands)
                output.extend([f".section {section}", f".balign {align}"])
                continue
            if opcode == "ENTRY":
                if pending_entry or has_entry:
                    raise ValueError("multiple ENTRY directives")
                pending_entry = True
                continue

            output.append(f"# {number} {json.dumps(str(path))}")
            is_code = opcode not in DIRECTIVES or (label and opcode not in NAMING)
            if section == ".text" and is_code:
                if first_code is None:
                    first_code = ".Llab_first_code"
                    output.append(f"{first_code}:")
                if not reset_placed and (pending_entry or not has_entry_directive):
                    output.extend([".global Reset_Handler", ".thumb_func", "Reset_Handler:"])
                    reset_placed = True
                if pending_entry:
                    output.append(".Llab_entry:")
                    pending_entry = False
                    has_entry = True

            output.extend(emit(label, opcode, operands, number))
        except (ValueError, KeyError) as error:
            raise ValueError(f"{path}:{number}: invalid Keil syntax: {line.strip()} ({error})") from error

    if pending_entry:
        raise ValueError(f"{path}: ENTRY needs a following code label or instruction")
    if not has_end:
        warn(path, len(lines), "no END directive; Keil requires one at the end of the file")
    if user_reset:
        output.append(".global Reset_Handler")
    elif not reset_placed:  # No code at all: park the CPU.
        output.extend([".section .text", ".global Reset_Handler", ".thumb_func",
                       "Reset_Handler:", "b Reset_Handler"])
    return "\n".join(output) + "\n"


def area_section(operands):
    """Map `AREA name, attr, ...` to a GNU section and its alignment."""
    attributes = [part.strip().upper() for part in operands.split(",")[1:]]
    align = 4  # Keil aligns every AREA to 4 bytes by default.
    for attribute in attributes:
        match = re.fullmatch(r"ALIGN\s*=\s*(\d+)", attribute)
        if match:
            align = 2 ** int(match[1])
        elif attribute not in {"CODE", "DATA", "READONLY", "READWRITE", "NOINIT", "CODEALIGN"}:
            raise ValueError(f"unsupported AREA attribute {attribute}")
    if "CODE" in attributes:
        if "READWRITE" in attributes or "NOINIT" in attributes:
            raise ValueError("CODE areas must be READONLY")
        return ".text", align
    if "DATA" not in attributes:
        raise ValueError("AREA needs CODE or DATA")
    if "NOINIT" in attributes:
        return ".bss", align
    if "READONLY" in attributes:
        return ".rodata", align
    return ".data", align  # Keil DATA areas are READWRITE by default.


def parse_line(line):
    if line[0].isspace():
        instruction = line.split(None, 1)
        return None, instruction[0].upper(), instruction[1] if len(instruction) > 1 else ""
    words = line.split(None, 2)
    first = words[0].upper()
    if first in DIRECTIVES and not looks_labelled(first, words):
        instruction = line.split(None, 1)
        return None, first, instruction[1] if len(instruction) > 1 else ""
    label = words[0].removesuffix(":")
    if not re.fullmatch(IDENTIFIER, label):
        raise ValueError("invalid label")
    return label, words[1].upper() if len(words) > 1 else "", words[2] if len(words) > 2 else ""


def looks_labelled(first, words):
    """Decide whether a directive name in column 1 is really a label, e.g. `end B end`."""
    if len(words) == 1:
        return False
    if first in NO_OPERANDS:
        return True
    if words[1].upper() in DIRECTIVES:
        return True
    return len(words) == 3 and re.fullmatch(IDENTIFIER, words[1]) is not None


def symbol_list(operands, directive):
    """EXPORT/IMPORT name [WEAK] -> .global/.extern or .weak."""
    match = re.fullmatch(r"\s*(" + IDENTIFIER + r")\s*(\[\s*WEAK\s*\])?\s*", operands, re.I)
    if not match:
        raise ValueError("expected one symbol name")
    return f".weak {match[1]}" if match[2] else f"{directive} {match[1]}"


def condition(operands):
    """Keil compares with = and <> (or /=); GNU as uses == and !=."""
    operands = re.sub(r"<>|/=", "!=", operands)
    return re.sub(r"(?<![<>=!])=(?!=)", "==", operands)


def emit(label, opcode, operands, number):
    if opcode == "EQU":
        if label is None:
            raise ValueError("EQU requires a label")
        return [f".equ {label}, {operands}"]
    if opcode == "RN":
        if label is None:
            raise ValueError("RN requires a label")
        register = operands.strip()
        return [f"{label} .req {'r' + register if register.isdigit() else register}"]

    prefix = [f"{label}:"] if label else []
    data = {"DCB": (1, ".byte"), "DCW": (2, ".hword"), "DCD": (4, ".word"), "DCQ": (8, ".quad"),
            "DCWU": (1, ".hword"), "DCDU": (1, ".word"), "DCQU": (1, ".quad")}
    if opcode in data:
        size, directive = data[opcode]
        values = split_operands(operands)
        if not values:
            raise ValueError(f"{opcode} needs at least one value")
        align = [f".balign {size}"] if size > 1 else []
        if opcode != "DCB":
            return align + prefix + [f"{directive} {', '.join(values)}"]
        return prefix + [f"{'.ascii' if value.startswith(chr(34)) else '.byte'} {value}"
                         for value in values]
    if opcode == "FILL":
        parts = split_operands(operands)
        if not 1 <= len(parts) <= 3:
            raise ValueError("FILL takes count{, value{, size}}")
        count, value, size = (parts + ["0", "1"][len(parts) - 1:])[:3]
        return prefix + [f".fill ({count}) / ({size}), {size}, {value}"]
    if opcode in {"PROC", "FUNCTION"}:
        if label is None:
            raise ValueError(f"{opcode} requires a label")
        return [f".type {label}, %function", ".thumb_func"] + prefix
    if opcode in {"ARM", "CODE32"}:
        raise ValueError("the Cortex-M3 only runs Thumb code")
    if opcode in {"EXPORT", "GLOBAL"}:
        return prefix + [symbol_list(operands, ".global")]
    if opcode in {"IMPORT", "EXTERN"}:
        return prefix + [symbol_list(operands, ".extern")]
    directives = {
        "ALIGN": f".balign {operands or 4}",
        "SPACE": f".space {operands}",
        "%": f".space {operands}",
        "THUMB": ".thumb",
        "CODE16": ".thumb",
        "LTORG": ".ltorg",
        "IF": f".if {condition(operands)}",
        "ELIF": f".elseif {condition(operands)}",
        "ELSE": ".else",
        "ENDIF": ".endif",
    }
    if opcode in directives:
        return prefix + [directives[opcode]]
    if opcode in {"", "ENDP", "ENDFUNC", "PRESERVE8", "REQUIRE8"}:
        return prefix
    return prefix + [f".loc 1 {number} 0", f"{opcode} {operands}"]


if __name__ == "__main__":
    source_path = Path(sys.argv[1])
    try:
        result = translate(source_path, source_path.read_text())
    except ValueError as error:
        sys.exit(str(error))
    Path(sys.argv[2]).write_text(result)
