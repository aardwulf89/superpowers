# Known Fork Divergences

These are deliberate removals or changes in this fork. When you merge a pcvelz
release or `pcvelz/dev`, keep this fork's side. Never bring them back, update
them, or "fix" their absence.

## Brainstorming visual companion: removed

This fork has none of the following:

- `skills/brainstorming/visual-companion.md`
- the browser server: `skills/brainstorming/scripts/` holds only `next-spec-id`
- `tests/brainstorm-server/`
- a `visualCompanion` key in `workflow.json`, `hooks/session-start`,
  `hooks/onboard-features.json` or `commands/onboard.md`
- the Visual Companion row and section in `README.md`, and the
  `visualCompanion` section in `docs/workflow-config-flow.md`

If a merge adds or changes any of these, drop the incoming change. For
conflicts in `skills/brainstorming/SKILL.md`, take upstream's other edits but
leave out the visual companion: no offer, no "Visual Companion" section, and
sketches stay in text only.

## Plan execution handoff: no menu, always Native

`writing-plans`' Execution Handoff asks nothing. It invokes
`executing-plans` directly, and the plan header names only
`executing-plans`. `subagent-driven-development` stays in the tree and runs
only when your human partner asks for it by name.

If a merge brings back the "Subagent-Driven (this session)" / "Native (this
session)" `AskUserQuestion` menu, or brings `subagent-driven-development`
back into the plan header, drop that part of the change.
`hooks/pre-askuser-handoff-guard` stays as upstream ships it: it fires only
on `AskUserQuestion`, and the `executing-plans` invocation disarms it.
