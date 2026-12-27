"""Render skool2html operands in the form the ASM output carries.

`skool2html` constructs its `SkoolParser` with no `asm_mode`, so `@isub` and
`@ssub` are never read and `substitute_labels` — the pass that turns an address
into an `@equ` name — is never run. The published listing therefore shows a raw
number wherever the ASM shows a named constant, and no command-line option,
`[Config]` key or `-c`/`-I` parameter reaches `asm_mode`.

Naming this module as `[Config] InitModule` replaces the `SkoolParser` name that
`skool2html` holds with a wrapper. The wrapper parses the skool a second time in
ASM mode and copies each instruction's operand text onto the parse the site is
built from, so the page and the `.asm` read alike. An operand link then opens the
entry of the label that the text names, whatever stands at `label+offset`.

Only `instruction.operation` and `instruction.reference` are touched, and only
after the parse has finished. The snapshot, the instruction byte values, the
entry sizes and the reference graph are all computed before this runs and are
left as they were, so nothing here can change what the disassembly assembles to
or what the image macros read.

The second parse is in @ssub mode, the mode the build renders the `.asm` in.

An `[OtherCode]` listing is parsed by `SkoolParser.clone`, which builds its
parser from inside `skoolkit.skoolparser` and never sees the name replaced here.
So `clone` is wrapped too, and every listing on the site reads as its source.
"""

import html as _html
import re

from skoolkit import skool2html
from skoolkit.skoolparser import Reference, RemoteEntry, SkoolParser

# SkoolParser's asm_mode for @ssub, the mode `skool2asm -s` renders in.
SSUB_MODE = 2
# Added to asm_mode, it reads the skool whole, as the HTML parse does. A skool
# with no `@start`, such as an [OtherCode] listing's, would otherwise parse to
# nothing in ASM mode.
IGNORE_START_END = 4
# A label or @equ name in an operand. A hexadecimal number and quoted text hold none.
NAME = re.compile(r'(?<![\w$"])[A-Za-z_]\w*')
# What an operand is made of: quoted text, or one other character.
PART = re.compile(r'"(?:\\.|[^"\\])*"|.')


def asm_operands(skoolfile, case, base, create_labels, asm_labels, label_fmt, variables):
    """Return {address: operand text} as the ASM output would spell it,
    {label: address} and the set of `@equ` names.

    Addresses carrying more than one instruction are left out: a sub directive
    that inserts or overwrites instructions makes the two parses disagree about
    what lives at that address, and there is then no one operand to copy.
    """
    parser = SkoolParser(skoolfile, case=case, base=base,
                         asm_mode=SSUB_MODE + IGNORE_START_END,
                         create_labels=create_labels, asm_labels=asm_labels,
                         label_fmt=label_fmt, variables=variables)
    operations, labels = {}, {}
    for entry in parser.memory_map:
        for instruction in entry.instructions:
            if instruction.address is not None:
                operations.setdefault(instruction.address, []).append(instruction.operation)
                if instruction.asm_label:
                    labels[instruction.asm_label] = instruction.address
    return {a: ops[0] for a, ops in operations.items() if len(ops) == 1}, labels, \
        {name for name, _ in parser.equs}


def substituted_addr_str(old, new, addr_str):
    """Return the text `new` carries where `old` carried `addr_str`, or None.

    The two operations differ only in how their operands are spelled, so the
    text that replaced `addr_str` is what `new` holds between the parts of `old`
    that surround it. None means the correspondence is not unambiguous.
    """
    if old.count(addr_str) != 1:
        return None
    head, _, tail = old.partition(addr_str)
    if len(new) < len(head) + len(tail) or not new.startswith(head) or not new.endswith(tail):
        return None
    return new[len(head):len(new) - len(tail)] or None


def operands(operation):
    """Return the operands after the mnemonic, each without the brackets that
    enclose all of it. In `(stack+$80)/$100` they enclose a part."""
    found, depth, outer = [''], 0, True
    for part in PART.findall(operation.partition(' ')[2]) + [',']:
        if part == ',':
            if outer and found[-1][:1] == '(':
                found[-1] = found[-1][1:-1]
            found.append('')
            outer = True
            continue
        # Text outside every bracket, or a second pair of them.
        outer = outer and (depth > 0 or not found[-1] and part == '(')
        depth += (part == '(') - (part == ')')
        found[-1] += part
    return found[:-1]


def label_named(text, constants):
    """Return the label that `text` names, alone or with an offset, or None.

    Every name but an `@equ` one counts as a label. The distance between two
    labels names a size, and `label/$100` a page.
    """
    names = NAME.findall(text)
    if not names or names[0] in constants or not text.startswith(names[0]):
        return None
    rest = text[len(names[0]):]
    if rest and (rest[0] not in '+-' or any(name not in constants for name in names[1:])):
        return None
    return names[0]


def substitute_operands(parser, operations, labels, constants):
    """Rewrite each instruction's operand text, and link it to the label it names.

    `HtmlWriter` builds an operand link by replacing `reference.addr_str` in the
    operation, so an address that has become a name would leave the link with
    nothing to wrap. Each reference is re-pointed at the text that took the
    address's place, and told to use that text rather than the target's label,
    so the link ends up around the name the reader now sees.

    The reference comes from the operand's value, so `label+offset` can have the
    address of another entry, or no reference where no instruction starts there.
    It gets the one of its label in both cases. Where several operands changed,
    the first label among them gets the link. An `@equ` name keeps its reference
    if it stands alone and its value is the address of an entry.
    """
    entries = {instruction.address: entry for entry in parser.memory_map
               for instruction in entry.instructions if instruction.address is not None}
    for entry in parser.memory_map:
        for instruction in entry.instructions:
            if instruction.address is None:
                continue
            new = operations.get(instruction.address)
            if new is None:
                continue
            new = _html.escape(new, False)
            if new == instruction.operation:
                continue
            reference = instruction.reference
            text = None
            if reference is not None:
                text = substituted_addr_str(instruction.operation, new, reference.addr_str)
                if text is None and reference.addr_str in operands(new):
                    text = reference.addr_str
            if text is not None:
                instruction.reference = named_reference(
                    reference._replace(addr_str=text, use_label=False), entries, labels, constants)
            else:
                instruction.reference = first_label(new, entries, labels, constants)
            instruction.operation = new


def first_label(operation, entries, labels, constants):
    """Return a reference for the first operand that names a label, or None.

    `HtmlWriter` links every place that holds the text of the reference, so a text
    that also stands inside another operand is passed over.
    """
    texts = operands(operation)
    for text in texts:
        address = labels.get(label_named(text, constants))
        if address in entries and texts.count(text) == operation.count(text):
            return Reference(entries[address], address, text, False)
    return None


def named_reference(reference, entries, labels, constants):
    """Return `reference` for the name in its text, or None if that has no entry.

    A label that this listing does not have is one of the listing that `@remote`
    names, and the reference opens the address it has there.
    """
    text = reference.addr_str
    label = label_named(text, constants)
    if label in labels:
        address = labels[label]
        return reference._replace(entry=entries[address], address=address) \
            if address in entries else None
    if not NAME.search(text) or label and isinstance(reference.entry, RemoteEntry):
        return reference
    alone = NAME.fullmatch(text) and reference.address == reference.entry.address
    return reference if alone else None


def _parse(skoolfile, **kwargs):
    parser = SkoolParser(skoolfile, **kwargs)
    if kwargs.get('html') and skoolfile != '-':
        substitute_operands(parser, *asm_operands(
            skoolfile,
            kwargs.get('case', 0),
            kwargs.get('base', 0),
            kwargs.get('create_labels', False),
            kwargs.get('asm_labels', True),
            kwargs.get('label_fmt'),
            kwargs.get('variables', ())
        ))
    return parser


_clone = SkoolParser.clone


def _clone(self, skoolfile, _clone=_clone):
    parser = _clone(self, skoolfile)
    if parser.mode.html and skoolfile != '-':
        substitute_operands(parser, *asm_operands(
            skoolfile,
            self.case,
            self.base,
            self.mode.create_labels,
            self.mode.asm_labels,
            self.label_fmt,
            tuple(self.fields['vars'].items())
        ))
    return parser


skool2html.SkoolParser = _parse
SkoolParser.clone = _clone
