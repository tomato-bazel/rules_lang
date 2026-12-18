"""Polyglot.Gnomon — aspect definitions.

`gnomon_spec_aspect` walks a target's dep graph collecting every
`GnomonSpecInfo` it can find. Used by consumers that want to discover
all specs reachable from a root target without each one explicitly
listing them — e.g. a doc-gen rule, a fixture-validation rule, or
a build-time metrics collector.

This aspect is INFORMATIONAL — it doesn't run actions, it just
gathers SpecInfo records via the `GnomonSpecCollection` provider
so consumers can iterate.

Direct consumers like `gnomon_emit` that depend on exactly one
spec read `GnomonSpecInfo` from the `spec` attr directly and don't
need this aspect — the aspect's purpose is *additional* consumer
extensibility per the architecture decision in INTERNAL.md.
"""

load(":gnomon_providers.bzl", "GnomonSpecInfo")

# buildifier: disable=name-conventions
#
# Bazel convention wants a provider's name to end in `Info` — this one predates
# the lint being run at all (rules_lang had no CI until now), and its sibling
# `GnomonSpecInfo` does comply. Renaming it to `GnomonSpecCollectionInfo` is the
# correct fix, but it is a PUBLIC API break for a published module: the symbol is
# documented in docs/gnomon.md, so the rename needs a version bump and a stardoc
# regen, which does not belong in the commit that introduces CI. Suppressed here
# so the new lint job reflects the repo's real state instead of being weakened;
# tracked as the one known deviation. No consumer outside this repo reads it
# (grepped across both orgs), so the rename stays cheap whenever it happens.
GnomonSpecCollection = provider(
    doc = "Collected GnomonSpecInfo records reachable from a target via deps / spec / specs edges.",
    fields = {
        "specs": "depset of GnomonSpecInfo records.",
    },
)

def _gnomon_spec_aspect_impl(target, ctx):
    direct = [target[GnomonSpecInfo]] if GnomonSpecInfo in target else []
    transitive = []
    rule_attr = ctx.rule.attr

    # Walk the conventional edges where SpecInfo would flow:
    # generic `deps`, single-`spec`, and aspect-discoverable lists.
    for attr_name in ("deps", "spec", "specs"):
        attr_val = getattr(rule_attr, attr_name, None)
        if attr_val == None:
            continue
        deps = attr_val if type(attr_val) == "list" else [attr_val]
        for dep in deps:
            if GnomonSpecCollection in dep:
                transitive.append(dep[GnomonSpecCollection].specs)
    return [GnomonSpecCollection(specs = depset(direct = direct, transitive = transitive))]

gnomon_spec_aspect = aspect(
    implementation = _gnomon_spec_aspect_impl,
    attr_aspects = ["deps", "spec", "specs"],
    provides = [GnomonSpecCollection],
    doc = """\
Walks a target's deps / spec / specs attrs collecting `GnomonSpecInfo`
records. Adds an `GnomonSpecCollection` provider with a depset of all
specs reachable through that subgraph.

Apply to rule attrs via `attr.label(aspects = [gnomon_spec_aspect])`
in a consumer rule's definition. Then inside that rule's impl,
read `ctx.attr.<edge>[GnomonSpecCollection].specs` to iterate the
specs.
""",
)
