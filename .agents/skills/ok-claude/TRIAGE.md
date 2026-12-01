# Triage

Decide whether an agent can implement the issue, following the installed plugin's `triage` skill ("Triage a specific issue or PR") with these changes for an unattended run:

- **Recommend, then decide.** Don't wait for direction after step 2: make the call yourself.
- **Verify** as the skill says (reproduce a bug where you can; the environment can run the app and specs). Verify a screen reader report with the `screen-reader-bug` skill.
- **Sourced layout.** For a UI change, every layout value the change needs (sizes, widths, gaps, padding, alignment, placement) comes from the issue's text, from values read from its Figma design (e.g., colors, type), or from a convention established in the codebase or `DESIGN_STANDARDS.md` (e.g., the spacing between form inputs). A screenshot shows intent, not values: any value you would have to estimate is a question for the `human please` comment, naming the element and the property. A mockup also shows one viewport with its own content, so how the layout adapts at other sizes (e.g., tablet, phone: wrapping, stacking, alignment, what stays visible) is sourced the same way. Use a given value as given: turning it into a different rule (e.g., a stated height into a minimum height) or deriving a value from the issue's goal (e.g., "so users can see the table") is a guess too. When content may not fit a given size, ask what should give (e.g., the box grows, the text truncates, or it scrolls). LAY-4 is a constraint (e.g., no horizontal scroll at 320px), not a source for the layout that meets it: ask how the layout should adapt. An agent brief gives each layout value with its source.
- **Scope from the text.** An agent brief can narrow or clarify what the issue's text asks for, but can't add to it. Use the mockup only to fill in details of elements the text names. List an element shown only in the mockup under the brief's **Out of scope** ("in the mockup, not the text"), never under Desired behavior or the acceptance criteria. If the text seems to have left one out by mistake, say so there; don't add it.
- **Don't grill.** Questions you would have asked the maintainer go into the `human please` comment instead.
- **Don't close the issue or write to `.out-of-scope/`**, whatever the outcome, and don't mention `.out-of-scope/` in comments.
- **Earlier triage**: if the issue has triage comments from an earlier run, follow the skill's "Resuming a previous session": read the answers given since, and don't re-ask what's resolved.

Map the outcome with the triage labels in AGENTS.md ("Agent skills"):

- **`ready-for-agent`**: the issue's text (with its comments, later ones taking precedence, as AGENTS.md says) is enough for an agent to implement it without coming back with questions. Post an agent brief (the skill's `AGENT-BRIEF.md`) when the issue isn't already clear enough on its own, e.g., when its comments changed the scope or the acceptance criteria are implicit. Then replace `ok claude : on it` with `ok claude : implement`, which starts implementation.
- **Anything else** (`needs-info`, `ready-for-human`, `wontfix`): post a comment with a one- or two-sentence explanation of why a person is needed (a judgement call, design decision, missing information, outside access, manual testing, or a recommendation not to do it), then the questions a person should answer, if any, as a numbered list, each specific enough to answer in a line or two. Then replace `ok claude : on it` with `ok claude : human please`.

Don't change the issue's project board Status.
