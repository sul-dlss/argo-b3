---
name: write-ticket
description: Interview a product owner or designer about one ticket-sized idea, then write a complete, actionable ticket for it, or rewrite an existing ticket.
disable-model-invocation: true
---

# Write Ticket

The user is a product owner or designer with one ticket-sized idea (a feature, change, or bug from the user's point of view), or an existing ticket to rewrite. Reach a shared understanding of **what** should happen and **why**, then write one ticket a developer can build without coming back with questions about behaviour. The user knows the domain; you know the code. Use the code to make questions concrete, but talk about behaviour, not implementation.

## 0. Prerequisites

- If `mattpocock-skills:grilling` isn't available, stop and tell the user to run `/plugin install mattpocock-skills@mattpocock`, restart, and rerun.
- Run `gh auth status`. Without a working `gh`, read issues from their public GitHub page and deliver only Markdown.

## 1. Starting point

Work from the description, any referenced issue (`gh issue view <n> --comments`; later comments override the body), and screenshots (note what each shows). When rewriting, note what the ticket already settles, what's vague, and where comments contradict it; view its images or ask what they show. For a screen reader bug, ask for each item in "What a report needs" in `.claude/skills/screen-reader-bug/SKILL.md`.

## 2. Current behaviour

Read `GLOSSARY.md` and the area's `README.md` sections, then have a sub-agent report, in user terms: the pages and forms involved, what they show, who can use them, what happens on save, and **similar features** with their patterns (where they live, labels, controls, how they confirm success and report errors, what a screen reader hears, who can use them).

When behaviour depends on another SDR service or gem, read the local checkout named in `AGENTS.md` References, or `bundle show <gem>`; otherwise tell the user you're fetching it and shallow-clone it from `github.com/sul-dlss` into `${TMPDIR:-/tmp/}write-ticket-sources/<repo>` (reuse earlier clones; for a gem, the tag in `Gemfile.lock`). Never ask the user a fact the code can answer; what you can't confirm goes under Assumptions to confirm.

## 3. Scope

If the idea holds independent topics that could ship separately, name them and recommend splitting; let the user choose.

## 4. Grill

Run `mattpocock-skills:grilling`, focused on:

- who the user is and their goal; where this happens and how they get there; what they see and do; labels and wording; empty, error, and edge cases; permissions; existing objects and data; what's excluded; how to check it works.
- **The unseen** (`DESIGN_STANDARDS.md` "Accessibility"): names of icon-only controls, alt text, words announced on changes without a page load, where focus lands, text equivalents for color or position, keyboard alternatives to drag or hover. Propose wording and let the user confirm it.
- **Consistency**: if a similar feature was identified in step 2, name the similar feature and recommend its pattern; ask why when the user departs from it; point out where similar features disagree.
- **Not** classes, tables, jobs, or how to build it. Raise behavioural consequences the code shows (e.g., it also affects bulk actions).
- When rewriting, don't re-ask what the ticket settles; spend the rounds on its gaps.
- Use GLOSSARY terms, and correct ambiguous ones gently.

## 5. Check for holes

When the user confirms shared understanding, review the decisions before drafting. Check the code for each, including other SDR repos:

- **Downstream**: what each service, workflow, or viewer that acts on the newly allowed (or newly blocked) state does with it (e.g., assembly, OCR, GIS workflows, PURL, the embed viewer). Does it produce the result the user expects?
- **Siblings**: other rules, messages, or counts covering the same thing (e.g., resource-level vs item-level checks, every variant of a message), and other content types, pages, or flows sharing the rule (manage files, other deposit paths, Multi-Item Deposit steps, bulk actions). Do they now disagree?
- **States**: dark objects, first vs later versions, existing objects and data, results already recorded, legacy objects.
- **Later changes**: does the outcome flip, or go stale, when something else changes afterwards (another resource removed, a file republished or renamed)?
- **Heuristics**: anything the decision identifies by label, name, order, or a flag; how it misidentifies.
- **New or complex patterns**: a rule unlike its siblings, a new concept or message style, a cross-repo dependency or deploy order. Is there a simpler rule, or an existing pattern that fits?

Present the holes as one grilling round, most serious first, each with a recommended fix. Make facts you can't confirm into Assumptions to confirm. Repeat until no new holes appear.

## 6. Draft

```markdown
# <Title: the change, in the user's terms>

## What to build

<Who, where, what they do, what happens, in one to two sentences or a few bullets. Why, if it shaped the decisions. The feature(s) it works like.>

[Screenshot: <what it shows>]

## Acceptance criteria

- [ ] <One observable, checkable behaviour per line>

## Out of scope

- <Things discussed and deliberately excluded>

## Assumptions to confirm

- <Behaviour outside argo-b3 that couldn't be checked>
```

- Cover every decision, but state only what a developer could get wrong: leave out unchanged behaviour, anything implied by "works like <feature>", and the discussion.
- Write criteria someone can check by using the app, one short line each; quote exact wording, including announcements and focus destinations.
- Name followed features by their names in the app; record a deliberate departure with its reason.
- No file paths, class names, or code.
- For a screen reader bug, quote the words announced and expected, and name the screen reader, the browser, and their versions.
- Place each `[Screenshot: ...]` where it helps most; when rewriting, keep existing image Markdown.
- Omit empty sections.

Reread and cut aggressively. Show the draft, then what you cut, and, when rewriting, anything dropped from the original. Revise until the user approves.

## 7. Deliver

Ask whether to **create the issue** (`gh issue create --title ... --body-file ...`; when rewriting, `gh issue edit <n>`), then share the URL and, if there are screenshot placeholders, say images must be dropped in through GitHub's web UI. The other choice is **Markdown to paste**, in one code block. Without `gh`, give the Markdown and mention `brew install gh` and `gh auth login`. If the user moves on without answering, assume they copied the Markdown.
