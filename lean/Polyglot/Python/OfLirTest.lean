import Polyglot.Python.OfLir

/-! Guards for `Polyglot.Python.OfLir`: each supported construct renders as
documented and each unsupported one is the expected typed error. Compiling this
file runs them (`//lean:python_test`). -/

namespace Polyglot.Python.OfLirTest

open Polyglot.Core Polyglot.Python.OfLir

def ok (m : Lir.Module) : Option String :=
  match renderChecked m with
  | .ok s => some s
  | .error _ => none

def kind : LowerError → String
  | .wrongTarget .. => "wrongTarget"
  | .unsupported .. => "unsupported"
  | .badIdentifier .. => "badIdentifier"

/-- `m` fails with a `LowerError` of constructor `k`. -/
def rejects (k : String) (m : Lir.Module) : Bool :=
  match renderChecked m with
  | .ok _ => false
  | .error e => kind e == k

def one (d : Lir.TopDecl) : Option String := ok { decls := [d] }

def body (ds : List Lir.TopDecl) : Option String := ok { decls := ds }

/-- Every module starts with this line. -/
def fut : String := "from __future__ import annotations\n"

def nat : Lir.TypeExpr := .named "bigint" []

/-! ## Supported constructs -/

#guard one (.valDecl "ANSWER" true (some (.prim .int)) (.int 42)) ==
  some "from __future__ import annotations\n\nANSWER: int = 42\n"
#guard one (.valDecl "hidden" false none (.int (-3))) ==
  some "from __future__ import annotations\n\n_hidden = -3\n"
#guard one (.valDecl "S" true none (.str "a\"b\\c\nd\x01")) ==
  some "from __future__ import annotations\n\nS = \"a\\\"b\\\\c\\nd\\x01\"\n"
#guard one (.typeAlias "Loads" true (.named "Array" [nat])) ==
  some "from __future__ import annotations\n\nLoads = list[int]\n"
#guard one (.typeAlias "Index" true (.named "Record" [.named "string" [], .prim .unknown])) ==
  some "from __future__ import annotations\n\nIndex = dict[str, object]\n"
#guard one (.valDecl "F" true none
    (.arrow [("x", .prim .bool, false)] none (.expr (.tern (.ident "x") (.int 1) (.int 0))))) ==
  some "from __future__ import annotations\n\nF = (lambda x: (1 if x else 0))\n"
#guard one (.valDecl "O" true none (.obj [("a", some (.bool true)), ("b", none)])) ==
  some "from __future__ import annotations\n\nO = {\"a\": True, \"b\": b}\n"
#guard ok {
    comments := [.line "Generated."]
    decls := [
      .comment (.docBlock ["Settings."]),
      .interfaceDecl "Config" true [{ name := "capacity", doc := some (.line "Most tokens."), type := nat }],
      .enumDecl "Mode" true [("Fast", "fast")]] } ==
  some ("# Generated.\n\nfrom __future__ import annotations\nfrom dataclasses import dataclass\n" ++
    "from enum import Enum\n\n# Settings.\n@dataclass(frozen=True)\nclass Config:\n" ++
    "    # Most tokens.\n    capacity: int\n\nclass Mode(str, Enum):\n    Fast = \"fast\"\n")

-- Empty classes still parse.
#guard body [.interfaceDecl "Unit" true [], .enumDecl "Never" true []] ==
  some (fut ++ "from dataclasses import dataclass\nfrom enum import Enum\n\n@dataclass(frozen=True)\nclass Unit:\n    pass\n\nclass Never(str, Enum):\n    pass\n")

-- A comment line holding a line break stays a comment.
#guard body [.comment (.line "a\nb"), .valDecl "X" true none .nullLit] == some (fut ++ "\n# a\n# b\nX = None\n")

-- Raw Python passes through, parenthesized where an operand binds tighter.
#guard body [.raw .python "import math\nTAU = 2 * math.pi"] == some (fut ++ "\nimport math\nTAU = 2 * math.pi\n")
#guard body [.valDecl "N" true none (.call (.dot (.raw .python "a + b") "bit_length") [])] ==
  some (fut ++ "\nN = (a + b).bit_length()\n")
#guard body [.valDecl "R" true none (.dot (.int 1) "real")] == some (fut ++ "\nR = (1).real\n")
#guard body [.valDecl "T" true none (.tern (.raw .python "x or y") (.int 1) (.int 0))] ==
  some (fut ++ "\nT = (1 if (x or y) else 0)\n")
#guard body [.valDecl "K" true none (.arrow [] none (.expr (.int 1)))] == some (fut ++ "\nK = (lambda: 1)\n")

-- References to an unexported declaration use its private spelling, except
-- where a lambda parameter shadows it.
#guard body [
    .valDecl "base" false none (.int 1),
    .valDecl "X" true none (.ident "base"),
    .valDecl "O" true none (.obj [("base", none)]),
    .valDecl "F" true none (.arrow [("base", .prim .int, false)] none (.expr (.ident "base")))] ==
  some (fut ++ "\n_base = 1\n\nX = _base\n\nO = {\"base\": _base}\n\nF = (lambda base: base)\n")
#guard body [.typeAlias "T" false (.prim .int), .typeAlias "U" true (.named "Array" [.named "T" []])] ==
  some (fut ++ "\n_T = int\n\nU = list[_T]\n")

-- Annotations are not evaluated at import, so they may name later declarations.
#guard body [
    .interfaceDecl "A" true [{ name := "b", type := .named "B" [] }],
    .interfaceDecl "B" true []] ==
  some (fut ++ "from dataclasses import dataclass\n\n@dataclass(frozen=True)\nclass A:\n    b: B\n\n@dataclass(frozen=True)\nclass B:\n    pass\n")

-- `dataclass` and `Enum` are only reserved when the output imports them.
#guard (one (.valDecl "Enum" true none (.int 1))).isSome

-- `render` keeps the module importable only when lowering succeeds.
#guard render { decls := [.valDecl "x" true none (.int 1)] } ==
  "from __future__ import annotations\n\nx = 1\n"
#guard (render { decls := [.defaultExport (.int 1)] }).startsWith "raise SystemExit(\""

/-! ## Everything it cannot say faithfully is an error, never a comment -/

#guard rejects "wrongTarget" { decls := [.raw .typescript "export const x = 1;"] }
#guard rejects "wrongTarget" { decls := [.valDecl "x" true none (.raw .rust "1u8")] }
#guard rejects "wrongTarget" { decls := [.typeAlias "T" true (.raw .typescript "number")] }
#guard rejects "wrongTarget" { decls := [.raw (.other "fixture-other") "rejected fixture"] }
#guard rejects "unsupported" { decls := [.typeAlias "R" true (.record [("a", false, .prim .int)])] }
#guard rejects "unsupported" { decls := [.typeAlias "G" true (.named "Map" [.prim .string, .prim .int])] }
#guard rejects "badIdentifier" { decls := [.valDecl "class" true none (.int 1)] }
#guard rejects "badIdentifier" { decls := [.valDecl "kebab-case" true none (.int 1)] }
#guard rejects "badIdentifier" { decls := [.valDecl "1st" true none (.int 1)] }
#guard rejects "badIdentifier" { decls := [.valDecl "x" true none (.dot (.ident "o") "import")] }
#guard rejects "unsupported" { decls := [.valDecl "f" true none (.arrow [] none (.block [.retStmt (.int 1)]))] }
#guard rejects "unsupported" { imports := [.namedImp ["x"] "./x.ts"], decls := [] }
#guard rejects "unsupported" { decls := [.reExportAll "./x" false] }
#guard rejects "unsupported" { decls := [.defaultExport (.int 1)] }
#guard rejects "unsupported" { decls := [.interfaceDecl "I" true [{ name := "m", params := some [], type := .prim .void }]] }

-- Optional or repeated lambda parameters have no lambda spelling.
#guard rejects "unsupported" { decls := [.valDecl "f" true none (.arrow [("x", .prim .int, true)] none (.expr (.ident "x")))] }
#guard rejects "unsupported" { decls := [.valDecl "f" true none
    (.arrow [("x", .prim .int, false), ("x", .prim .int, false)] none (.expr (.ident "x")))] }
-- A parameter `_base` would capture the reference to the unexported `base`.
#guard rejects "unsupported" { decls := [
    .valDecl "base" false none (.int 1),
    .valDecl "f" true none (.arrow [("_base", .prim .int, false)] none (.expr (.ident "base")))] }

-- Two declarations with one Python spelling.
#guard rejects "unsupported" { decls := [.valDecl "x" true none (.int 1), .valDecl "x" true none (.int 2)] }
#guard rejects "unsupported" { decls := [.valDecl "x" false none (.int 1), .valDecl "_x" true none (.int 2)] }

-- Declarations that would shadow a name the output uses.
#guard rejects "unsupported" { decls := [.valDecl "int" true none (.int 1)] }
#guard rejects "unsupported" { decls := [.typeAlias "list" true (.prim .int)] }
#guard rejects "unsupported" { decls := [.valDecl "dataclass" true none (.int 1), .interfaceDecl "I" true []] }
#guard rejects "unsupported" { decls := [.enumDecl "E" true [], .valDecl "Enum" true none (.int 1)] }

-- Type aliases run at import, so they cannot name a later (or their own) declaration.
#guard rejects "unsupported" { decls := [.typeAlias "A" true (.named "B" []), .interfaceDecl "B" true []] }
#guard rejects "unsupported" { decls := [.typeAlias "A" true (.named "Array" [.named "A" []])] }

-- Members Python would not keep as written.
#guard rejects "unsupported" { decls := [.interfaceDecl "I" true [{ name := "a", type := .prim .int }, { name := "a", type := .prim .int }]] }
#guard rejects "unsupported" { decls := [.interfaceDecl "I" true [{ name := "__secret", type := .prim .int }]] }
#guard rejects "unsupported" { decls := [.enumDecl "E" true [("A", "a"), ("A", "b")]] }
#guard rejects "unsupported" { decls := [.enumDecl "E" true [("_A", "a")]] }
#guard rejects "unsupported" { decls := [.enumDecl "E" true [("mro", "a")]] }

end Polyglot.Python.OfLirTest
