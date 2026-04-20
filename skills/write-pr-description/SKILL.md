---
name: write-pr-description
description: >
  Use when creating a pull request description, writing a PR summary, or preparing a branch
  for review. Generates Slack-style PR descriptions with auto-detected JIRA tickets and
  feature flags. Interactive — pauses for user to select which commits to include.
---

# Write PR Description

Interactive skill that generates a Slack-style PR description by analyzing branch commits and code changes.

## Workflow

### Step 1: Gather Commits

The codebase uses a stacked-diff workflow (gh-stacked-diff), so changes may be on any branch including `main`. Show recent commits regardless of branch:

```bash
git log --oneline -20
```

This shows the last 20 commits. If the user needs more, increase the count.

### Step 2: Ask User to Select Commits

Present the commit list to the user via `AskUserQuestion` and ask which commits to include in the PR description. Use a multi-select question with up to 4 representative options if there are many commits, or describe them in the question text and let the user respond.

**You MUST pause here and wait for the user's response before continuing.**

### Step 3: Analyze

Using only the selected commits, perform these analyses:

**JIRA Tickets** — Extract from commit messages using pattern `^[A-Z]+-[0-9]+` at the start of each commit subject. Deduplicate. If none found, you will prompt the user to provide one.

**Feature Flags** — Get the diff for the selected commits and search for:
- Enum values matching `ANDROID_[A-Z_]+`
- Annotations matching `@For\w+Feature`
- Boolean injections named `is*Enabled` near feature flag qualifiers

To get the diff, use the selected commit range: `git diff <oldest-selected-commit>^..<newest-selected-commit>`. If only one commit is selected, use `git show <commit>`.

Deduplicate and list unique flag names. If none found, use `None`.

**Code Changes** — Read the diff of selected commits to understand what changed and why. Identify the key changes a reviewer should focus on.

### Step 4: Generate PR Description

Output the full PR description in this exact markdown structure. Surround all code references (class names, method names, field names, file paths, variable names, annotations, etc.) with backticks. **Always wrap the final output in a fenced code block** (triple backticks) so the user sees raw markdown they can copy-paste directly into GitHub.

```markdown
## Why

[1-3 sentences explaining the motivation/premise for this change. What problem exists? Why does it need fixing?]

## Approach

[Summary of the implementation approach. Explain what the fix/feature does and why this approach works compared to before. Keep to 2-4 sentences.]

## Key Changes

1. **[Component/layer name]** — [what changed and why, with `code references` in backticks]
2. **[Component/layer name]** — [what changed]
3. [Continue as needed]

<!--
### Demo

<img src="XXXCOPYURLXXX" alt="" width="300"/>

<video src="XXXCOPYURLXXX" alt="" width="300"/>

| Before | After |
| ------------- | ------------- |
| <img src="XXXCOPYURLXXX" alt="" width="300"/> | <img src="XXXCOPYURLXXX" alt="" width="300"/> |

| Before | After |
| ------------- | ------------- |
| <video src="XXXCOPYURLXXX" alt="" width="300"/> | <video src="XXXCOPYURLXXX" alt="" width="300"/> |

<details>
  <summary>Detailed Section (click me)</summary>

</details>
-->

#### Ticket: [TICKET-123](https://jira.tinyspeck.com/browse/TICKET-123)

#### Feature flag(s): `ANDROID_FLAG_NAME`
```

**Ticket format**: Always use explicit markdown links: `[SFM-2141](https://jira.tinyspeck.com/browse/SFM-2141)`. For multiple tickets, comma-separate them.

**Feature flags**: Wrap each in backticks. For multiple flags, comma-separate: `` `FLAG_A`, `FLAG_B` ``.

**If no JIRA ticket found**: Set ticket to `None` and add a note asking the user to fill it in.

## Safety

- **NEVER** run `git commit`, `git push`, `git add`, or any write git operations
- This skill only reads git state
- Output the description as text — do not create PRs automatically
