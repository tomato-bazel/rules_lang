import Polyglot.Core.Lir

namespace TypescriptSpec
open Polyglot.Core

/-- Strings that need escapes, documented interface members, and an enum:
the three TypeScript renderer defects fixed in Atlas 0.3.6. -/
def regressions : Lir.Module := {
  decls := [
    .valDecl "MULTILINE" true none (.str "first line\nsecond line"),
    .valDecl "CONTROLS" true none (.str "tab\tcr\rnul\x00ls\u2028"),
    .valDecl "QUOTES" true none (.str "it's C:\\temp"),
    .interfaceDecl "Config" true [
      { name := "capacity", doc := some (.line "Most tokens."),
        type := .named "bigint" [] },
      { name := "label", doc := some (.docBlock ["Display", "name."]),
        type := .prim .string }],
    .enumDecl "Decision" true [("ALLOW", "allow"), ("DENY", "it's\ndenied")],
  ]
}

end TypescriptSpec
