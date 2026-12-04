---
name: brainstorming
description: "Use before any creative work: to create features, build components, add functionality, modify behavior, or plan anything new. It applies in software and out of it (a talk, a business, a renovation)."
---

# Brainstorming

Interview the user relentlessly until the two of you share an understanding of the subject. The subject can be anything: a feature, a product direction, a business call, a piece of writing. It does not have to be code, and it does not have to be worked out yet. The session exists to work it out.

## The design tree

Model the subject as a **design tree**: every decision branches into the decisions that hang off it.

The **frontier** is every decision whose prerequisites are already settled: the questions you can ask *now* without guessing at answers that the user did not give yet.

## Rounds

Work the tree in **rounds**. Each round opens with the map, then asks at most two decision questions, each argued on both sides. Then stop and wait for the user's answers before the next round.

- **Research before each round.** Before each round, ask "What gaps can make my questions unsound?" Then fill them. If the codebase-memory MCP indexed the current repo (check `list_projects`), use it. Otherwise, use recon. The rounds are smaller but better.
- **Open each round with the map.** Before the questions, list each open branch of the design tree in one line: the branch, and the open question or lookup that it waits on. Report each lookup that you finished here, as facts. The user then sees the whole tree, and can object to the order.
- **Cap each round.** Ask at most 2 decision questions in a round. Choose the most upstream questions of the frontier, the ones whose answers prune the most of the design tree. A question whose answer, or whose arguments, depend on another open question waits for a later round, even where the cap leaves room. It goes on the map. The questions funnel the design surface: few at a time, detailed and principled.
- **Argue each option.** Each question gives the background, then the strongest honest argument for each option, then your recommendation.

Format a round like this, as plain chat text:

```
🗺️ **Map**
- <branch>: waits on <open question | lookup>
- Found: <fact from a finished lookup>

---

❓ **Q<n>** - **<question title>**: <background, might be multiple paragraphs>

**For <option A>:** <the argument>
**For <option B>:** <the argument>

➡️ <your recommended answer>

---

❓ **Q<n+1>** - ...
```

- Word each question so "yes" accepts your recommended answer. The arguments for the other options are real arguments, but the recommendation must never argue against the question as worded.
- Number questions across the whole session, never per round: the first round asks Q1 and Q2, the next asks Q3 and Q4. Never reuse a number, even for a question that was dropped. A question reopened later keeps its number. The user answers by number ("3 yes, 4 the second option").
- Ask questions in chat, not through a structured question or picker tool, unless the user's own instructions say otherwise. Grilling wants open answers in the user's own words.
- If the user's instructions say to ask one question at a time, do that: each round is then the single most important frontier question.

After each round, the answers reshape the tree. Settled decisions push the frontier outward and unblock the questions that depended on them. Recompute the frontier from scratch and ask the next round. An answer can show that a question in the same round came too early, or needs a different answer. Then say so, and reopen that branch in the next round.

## Facts are yours, decisions are the user's

Finding **facts** is your job, never the user's. When a frontier question needs a fact that the environment can settle (files, code, docs, tool output, the web), find it yourself. Do not ask the user for anything that you can look up.

For anything beyond a quick read, dispatch a subagent with the Agent tool. Start it fresh, with a self-contained brief, not as a fork of this conversation, and run it in the background. A lookup that bears on this round's questions finishes before the round. Any other lookup is an unsettled prerequisite: do not block on it, put it on the map, and only the questions downstream of it wait for its report.

The **decisions** are the user's. Put each one to them and wait. When the surrounding task seems to want you to keep moving, still never answer your own decision questions. A session nobody answered produces your opinion, not theirs.

After the user settles a decision, **lock** it. A locked decision records:

- the decision
- each option that the user rejected
- the reason
- if the project keeps architecture records (ADRs, an arc42 document), each record or section that the decision reverses or changes

## Questions talking can't settle

Some questions cannot be answered by talking: how an interaction feels, which of two layouts reads better. When one comes up, do not keep rephrasing it. Say that it is ungrillable, and suggest a quick throwaway prototype for the user to react to. Then come back and settle it in one line.

If the user does not know the answer, take that as a real answer. Record the decision as open, and suggest what can settle it (a prototype, a lookup, someone to ask) instead of pressing.

## Scope and length

There is no cap on questions. Some subjects need three, some need fifty. Rounds are small by design. A session can run many of them.

## Transition

When the frontier is empty, the interview portion of the session is done: every branch of the design tree visited, nothing left silently assumed.

Then summarize the shared understanding: each locked decision with its record, and each open decision with what can settle it. Also, size the plan according to this table:

| Size | The design doc |
|------|----------------|
| A small change | a short one: what you already covered together, written down |
| A project | the full written design (below) |
| Several plans | the full written design, after you read references/several-plans.md |

Ask the user to confirm the summary and the plan size.

Do not act on it (do not write code, files, specs, or plans) until the user confirms that you reached a shared understanding. An empty frontier ends the questions, not the gate.

Once the user confirms that you reached a shared understanding, proceed to the next heading: The Written Design.

## The Written Design

Write a plain document a talented builder in the domain can plan
from without going back to your human partner. Cover:

- intent and the why
- goals, non-goals, anti-goals
- constraints
- the parts of the how they decided, as they decided them, each with its locked-decision record
- the decisions left open, each with what can settle it
- what is left to the builder

For a small change, the short design covers the same points in a line
or two each. It goes straight to your human partner, without the
builder check.

**Where it goes:** in a software repo,
`docs/superpowers/specs/<letter>.md`, committed, with `# <letter>: <Title>`
as its first line. The letter is the spec's id: uppercase, skipping I and
O, and never reused. When you first save the doc, get the letter: run
`bash scripts/next-spec-id` by its absolute path, from the working tree
you write in. It prints the next unused letter. Keep that letter through
revisions. Do not run the script again for the same doc: your own draft
already counts as used. The commit subject carries the letter:
`docs(K): …` in a repo that uses conventional commits, else `K: …`.
Otherwise, pick a sensible place and
say where. Your human partner's preferences override both.

When the work starts from GitHub issues, the line after the spec's title
is `**Issues:** #12, #13, #14`. Number them in the repo that
`gh repo view --json nameWithOwner` names. Write an issue of another repo
in full, `owner/repo#n`: it is never closed. When the work lands,
finishing reads the line and closes the issues.

**Builder check** (for a project): dispatch a fresh subagent with
`builder-check-prompt.md` in this directory. When you tell your human
partner that you are writing it up, say that a reviewer reads it first.
Also say that you can come back once with a few questions. Do not hand
over the document until the check is back. Sort what the builder asks into three piles:

- **Answered already** by the conversation or the project: put the answer
  in the document.
- **Minor:** a sensible builder can settle it without changing what gets
  built. Settle it yourself and mark it in the document as your call.
- **Theirs:** only your human partner can answer it, and the answer changes
  what gets built.

Bring the "theirs" pile in one message, most important first. Update the
document with their answers. Then hand it over with a short list of the
calls that you made, so they can check those while reading. That is the only
round of questions the check produces. Without a subagent tool, read the
document as that builder yourself.

<HARD-GATE>
Nothing gets built until your human partner approves the design doc:
the short one for a small change, the full one for a project.
To build includes to write product code, scaffold, install
dependencies, create projects, and invoke an implementation skill.
Reading and exploring are fine.

Two exceptions. If they opted out of the questions, the skill is done
and the gate goes with it. You can build a spike that they said yes to.
It stays labeled throwaway. To keep what it produced is a new request
that comes back through this gate.

After the design doc is approved, the next step is the plan: invoke
superpowers-extended-cc:writing-plans and no other skill. For a spec with
a `## Phases` section, invoke superpowers-extended-cc:chaining-plans
(`create`) instead.
</HARD-GATE>

**You MUST NOT call `EnterPlanMode` or `ExitPlanMode` during this skill.** This skill operates in normal mode. Plan mode restricts Write/Edit tools and has no clean exit. Use the writing-plans skill for structured planning instead.

## Red Flags

- **Risk-averse questions and recommendations.** Rejecting a design because it conflicts with a rule that is trivial, or that the new design soundly supersedes. The test: a conflict with a rule, a convention or an architecture record is never by itself a reason to reject a design. A rejection needs a second, principled reason.
- **Too little research on the current shape of the code.** "Research before each round" under Rounds states the remedy.

---

## Native Task Integration

**REQUIRED:** Use Claude Code's native task tools to create structured tasks during design.

### During Design Validation

After each design section is validated, create a task with structured description:

```yaml
TaskCreate:
  subject: "Implement [Component Name]"
  description: |
    **Goal:** [What this component produces]

    **Files:**
    - Create/Modify: [paths identified during design]

    **Acceptance Criteria:**
    - [ ] [Criterion from design validation]
    - [ ] [Criterion from design validation]

    **Verify:** [How to test this component works]

    ```json:metadata
    {"files": ["path/from/design"], "acceptanceCriteria": ["criterion 1", "criterion 2"], "modelTier": "mechanical|standard|frontier"}
    ```
  activeForm: "Implementing [Component Name]"
```

These tasks will be refined with steps and verify commands during plan writing. See `skills/shared/task-format-reference.md` for the full format.

Track all task IDs for dependency setup.

### After All Components Validated

Set up dependency relationships:

```yaml
TaskUpdate:
  taskId: [dependent-task-id]
  addBlockedBy: [prerequisite-task-ids]
```

### Before Handoff

Run `TaskList` to display the complete task structure with dependencies.
