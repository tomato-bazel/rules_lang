import Polyglot.Core.Lir

/-!
# `Polyglot.Python.OfLir` — Lir → Python 3.9+

The checked Python projection behind `gnomon_emit(target = "python")`. Unlike the
TypeScript and Rust lowerings, it is not part of the prebuilt atlas: rules_lang
ships this source and compiles it against `//lean:atlas` (`//lean:python`).

Lir is shaped like TypeScript: declarations, record types and small
expressions, with no arithmetic, loops or arrays. That suits contracts (names,
constants, record shapes, docs) and not algorithms. Anything this renderer
cannot express faithfully is a `LowerError`, which fails the build; it never
degrades to a comment.

| Lir | Python |
|---|---|
| `interfaceDecl` | `@dataclass(frozen=True)` class; member docs become `#` lines |
| `enumDecl` | `class N(str, Enum)` |
| `typeAlias` | `N = <type>` |
| `valDecl` | `N: T = e` |
| unexported declaration | the same, spelled `_N`, and so is every reference to it |
| `comment` | `#` lines, attached to the declaration that follows |
| `.prim .int`, `.named "bigint" []` | `int` |
| `.named "Array" [t]` | `list[t]` |
| `.tern c a b` | `(a if c else b)` |
| `.arrow ps _ (.expr e)` | `(lambda ps: e)` |
| `.raw .python s` | `s`, verbatim (parenthesized where an operand binds tighter) |

Rejected:

* imports and re-exports, default exports, interface methods, anonymous record
  types, arrow bodies with statements, optional arrow parameters, and raw code
  for another target;
* names that are not Python identifiers or are Python keywords;
* two top-level declarations with the same Python spelling, and declarations
  that would shadow a name the output itself relies on (`str`, `int`, `float`,
  `bool`, `object`, `list`, `dict`, and `dataclass` or `Enum` when the module
  uses them);
* a type alias that refers to a declaration at or after its own position:
  aliases are evaluated when the module is imported, unlike annotations;
* duplicate fields, enum members, or lambda parameters; interface fields named
  `__x` (Python mangles them); enum members named `_x` or `mro`, which Python's
  `Enum` does not treat as ordinary members.
-/

namespace Polyglot.Python.OfLir

open Polyglot.Core

/-! ## Errors -/

inductive LowerError where
  /-- A raw fragment is tagged for a target other than Python. -/
  | wrongTarget (target : Lir.Target) (where_ : String)
  /-- A construct with no faithful Python projection. -/
  | unsupported (what : String)
  /-- A name that is not a Python identifier, or is a Python keyword. -/
  | badIdentifier (name : String)
  deriving Repr, Inhabited

abbrev Lower (α : Type) := Except LowerError α

/-! ## Names -/

def keywords : List String :=
  ["False", "None", "True", "and", "as", "assert", "async", "await", "break", "class",
   "continue", "def", "del", "elif", "else", "except", "finally", "for", "from", "global",
   "if", "import", "in", "is", "lambda", "nonlocal", "not", "or", "pass", "raise",
   "return", "try", "while", "with", "yield"]

/-- Builtins the renderer emits for Lir's primitive and generic types. -/
def builtins : List String := ["str", "int", "float", "bool", "object", "list", "dict"]

/-- `name` unchanged when it is a usable Python identifier (ASCII subset). -/
def ident (name : String) : Lower String :=
  let ok (c : Char) := c.isAlphanum || c == '_'
  match name.toList with
  | [] => throw (.badIdentifier name)
  | c :: cs =>
    if c.isDigit || !(ok c && cs.all ok) || keywords.contains name then
      throw (.badIdentifier name)
    else pure name

/-- The private spelling of an unexported name. -/
def declName (name : String) (exported : Bool) : Lower String := do
  let n ← ident name
  pure (if exported then n else "_" ++ n)

/-- Names of the module's unexported top-level declarations. -/
abbrev Hidden := List String

/-- A reference to `name`, which is spelled `_name` when it is unexported. -/
def ref (hidden : Hidden) (name : String) : Lower String := do
  let n ← ident name
  pure (if hidden.contains n then "_" ++ n else n)

/-- Fails on the first name in `names` that occurs twice. -/
def distinct (what : String) (names : List String) : Lower Unit := do
  let _ ← names.foldlM (init := ([] : List String)) fun seen n =>
    if seen.contains n then throw (.unsupported s!"two {what} named {n}") else pure (n :: seen)

/-! ## Literals -/

def hex2 (n : Nat) : String :=
  let d := Nat.toDigits 16 n
  String.ofList (List.replicate (2 - d.length) '0' ++ d)

/-- A double-quoted Python string literal for `s`. -/
def pyString (s : String) : String :=
  let esc (c : Char) : String :=
    if c == '\\' then "\\\\"
    else if c == '"' then "\\\""
    else if c == '\n' then "\\n"
    else if c == '\r' then "\\r"
    else if c == '\t' then "\\t"
    else if c.toNat < 0x20 || c.toNat == 0x7f then "\\x" ++ hex2 c.toNat
    else c.toString
  "\"" ++ String.join (s.toList.map esc) ++ "\""

/-! ## Types -/

def prim : Lir.PrimType → String
  | .string => "str"
  | .int => "int"
  | .bool => "bool"
  | .void => "None"
  | .unknown => "object"

partial def type (hidden : Hidden) : Lir.TypeExpr → Lower String
  | .prim p => pure (prim p)
  | .named "bigint" [] => pure "int"
  | .named "number" [] => pure "float"
  | .named "string" [] => pure "str"
  | .named "boolean" [] => pure "bool"
  | .named "Array" [t] | .named "ReadonlyArray" [t] => do pure s!"list[{← type hidden t}]"
  | .named "Record" [k, v] => do pure s!"dict[{← type hidden k}, {← type hidden v}]"
  | .named n [] => ref hidden n
  | .named n _ => throw (.unsupported s!"generic type {n}")
  | .record _ => throw (.unsupported "anonymous record type (declare an interface)")
  | .raw .python s => pure s
  | .raw t _ => throw (.wrongTarget t "type")

/-- Every name a type refers to, including the generic heads. -/
partial def typeRefs : Lir.TypeExpr → List String
  | .named n args => n :: args.flatMap typeRefs
  | .record fields => fields.flatMap fun (_, _, t) => typeRefs t
  | _ => []

/-! ## Expressions -/

mutual

partial def expr (hidden : Hidden) : Lir.Expr → Lower String
  | .str s => pure (pyString s)
  | .int i => pure (toString i)
  | .bool b => pure (if b then "True" else "False")
  | .nullLit => pure "None"
  | .ident n => ref hidden n
  | .obj fields => do
    let parts ← fields.mapM fun (k, v) => do
      let value ← match v with
        | some e => expr hidden e
        | none => ref hidden k
      pure s!"{pyString k}: {value}"
    pure ("{" ++ ", ".intercalate parts ++ "}")
  | .call f args => do pure s!"{← receiver hidden f}({", ".intercalate (← args.mapM (expr hidden))})"
  | .dot e n => do pure s!"{← receiver hidden e}.{← ident n}"
  | .tern c a b => do
    pure s!"({← operand hidden a} if {← operand hidden c} else {← operand hidden b})"
  | .arrow params _ (.expr body) => do
    let names ← params.mapM fun (n, _, optional) => do
      if optional then throw (.unsupported s!"optional parameter {n}")
      ident n
    distinct "lambda parameters" names
    if let some p := names.find? fun p => hidden.any (fun h => "_" ++ h == p) then
      throw (.unsupported s!"lambda parameter {p} would capture an unexported name")
    -- A parameter shadows the top-level declaration it names.
    let body ← expr (hidden.filter (!names.contains ·)) body
    if names.isEmpty then pure s!"(lambda: {body})"
    else pure s!"(lambda {", ".intercalate names}: {body})"
  | .arrow _ _ (.block _) => throw (.unsupported "arrow function with a statement body")
  | .raw .python s => pure s
  | .raw t _ => throw (.wrongTarget t "expression")

/-- `e` where a conditional expression's operands go: raw text is
parenthesized, since it may contain anything. -/
partial def operand (hidden : Hidden) (e : Lir.Expr) : Lower String := do
  let s ← expr hidden e
  match e with
  | .raw .. => pure s!"({s})"
  | _ => pure s

/-- `e` before `.member` or `(args)`: raw text and integers are
parenthesized (`1.real` does not parse). -/
partial def receiver (hidden : Hidden) (e : Lir.Expr) : Lower String := do
  let s ← expr hidden e
  match e with
  | .raw .. | .int _ => pure s!"({s})"
  | _ => pure s

end

/-! ## Comments -/

def commentLines : Lir.Comment → List String
  | .line s => [s]
  | .block ls => ls
  | .docBlock ls => ls

/-- `#` lines for `c`; a line holding a line break becomes several. -/
def hashLines (indent : String) (c : Lir.Comment) : List String :=
  ((commentLines c).flatMap (·.splitOn "\n")).map fun l =>
    if l.isEmpty then indent ++ "#" else indent ++ "# " ++ l

/-! ## Top-level declarations -/

/-- The declared name of `d` and whether it is exported. -/
def topName : Lir.TopDecl → Option (String × Bool)
  | .typeAlias n e _ | .enumDecl n e _ | .interfaceDecl n e _ => some (n, e)
  | .valDecl n e _ _ => some (n, e)
  | _ => none

/-- One declaration's lines; `true` when it is a comment that attaches to the next. -/
def decl (hidden : Hidden) : Lir.TopDecl → Lower (List String × Bool)
  | .comment c => pure (hashLines "" c, true)
  | .typeAlias n exp t => do pure ([s!"{← declName n exp} = {← type hidden t}"], false)
  | .valDecl n exp ty e => do
    let lhs ← declName n exp
    let rhs ← expr hidden e
    match ty with
    | some t => pure ([s!"{lhs}: {← type hidden t} = {rhs}"], false)
    | none => pure ([s!"{lhs} = {rhs}"], false)
  | .interfaceDecl n exp members => do
    distinct s!"fields in interface {n}" (members.map (·.name))
    let body ← members.mapM fun m => do
      if m.params.isSome then throw (.unsupported s!"method {m.name} in interface {n}")
      if m.name.startsWith "__" then
        throw (.unsupported s!"field {m.name} in interface {n} (Python mangles __ names)")
      let doc := match m.doc with
        | some c => hashLines "    " c
        | none => []
      pure (doc ++ [s!"    {← ident m.name}: {← type hidden m.type}"])
    let body := if body.isEmpty then ["    pass"] else body.flatten
    pure (["@dataclass(frozen=True)", s!"class {← declName n exp}:"] ++ body, false)
  | .enumDecl n exp cases => do
    distinct s!"members in enum {n}" (cases.map (·.1))
    let body ← cases.mapM fun (k, v) => do
      if k.startsWith "_" || k == "mro" then
        throw (.unsupported s!"member {k} in enum {n} (not an ordinary Enum member)")
      pure s!"    {← ident k} = {pyString v}"
    let body := if body.isEmpty then ["    pass"] else body
    pure ([s!"class {← declName n exp}(str, Enum):"] ++ body, false)
  | .reExportAll .. | .reExportNamed .. | .reExportMixed .. => throw (.unsupported "re-export")
  | .defaultExport _ => throw (.unsupported "default export")
  | .raw .python s => pure (s.splitOn "\n", false)
  | .raw t _ => throw (.wrongTarget t "declaration")

/-! ## Module → String -/

/-- Render `m` as a Python module, or say exactly what it cannot express. -/
def renderChecked (m : Lir.Module) : Lower String := do
  unless m.imports.isEmpty do throw (.unsupported "imports")
  let uses (p : Lir.TopDecl → Bool) := m.decls.any p
  let usesDataclass := uses fun | .interfaceDecl .. => true | _ => false
  let usesEnum := uses fun | .enumDecl .. => true | _ => false
  -- Python spellings of the declared names must be distinct, and must not
  -- shadow a name the output itself relies on.
  let named := m.decls.filterMap topName
  let hidden := named.filterMap fun (n, exp) => if exp then none else some n
  let spelled ← named.mapM fun (n, exp) => declName n exp
  distinct "top-level declarations" spelled
  let reserved := builtins ++ (if usesDataclass then ["dataclass"] else []) ++
    (if usesEnum then ["Enum"] else [])
  if let some s := spelled.find? reserved.contains then
    throw (.unsupported s!"declaration {s} would shadow the {s} the output uses")
  -- A type alias is evaluated at import: whatever it names must already exist.
  let topNames := named.map (·.1)
  let (_, decls) ← m.decls.foldlM (init := (([] : List String), ([] : List (List String × Bool))))
    fun (seen, acc) d => do
      if let .typeAlias n _ t := d then
        if let some r := (typeRefs t).find? fun r => topNames.contains r && !seen.contains r then
          throw (.unsupported s!"type alias {n} refers to {r}, which is not declared before it")
      let seen := match topName d with
        | some (n, _) => n :: seen
        | none => seen
      pure (seen, acc ++ [← decl hidden d])
  let prelude :=
    ["from __future__ import annotations"] ++
    (if usesDataclass then ["from dataclasses import dataclass"] else []) ++
    (if usesEnum then ["from enum import Enum"] else [])
  -- A comment sits directly on the declaration after it; declarations are
  -- separated by one blank line.
  let (blocks, pending) := decls.foldl (init := (([] : List (List String)), ([] : List String)))
    fun (blocks, pending) (lines, attaches) =>
      if attaches then (blocks, pending ++ lines) else (blocks ++ [pending ++ lines], [])
  let blocks := if pending.isEmpty then blocks else blocks ++ [pending]
  let header := m.comments.flatMap (hashLines "")
  let sections := [header, prelude].filter (!·.isEmpty) ++ blocks
  pure ("\n\n".intercalate (sections.map ("\n".intercalate ·)) ++ "\n")

/-- The unchecked `render_fn` rules_lang also requires. A failure becomes a
module that raises on import, so it cannot be used by accident; `gnomon_emit`
calls `renderChecked`, which fails the build instead. -/
def render (m : Lir.Module) : String :=
  match renderChecked m with
  | .ok s => s
  | .error e => s!"raise SystemExit({pyString s!"Polyglot.Python.OfLir lowering failed: {repr e}"})\n"

end Polyglot.Python.OfLir
