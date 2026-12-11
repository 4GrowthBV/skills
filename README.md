# 4Growth skills for external developers

This repository holds the skills for **developers outside 4Growth** who work in our repositories, such as the game-toolkit Unity project. Internal 4Growth skills are kept elsewhere.

A skill is a folder with a `SKILL.md` file: plain text with our agreements for one kind of task. AI assistants such as Claude Code, OpenAI Codex, Gemini CLI and GitHub Copilot load them when a task fits. You can also just read them; each one is a few pages.

## Skills

| Skill | What it covers | Use it when |
|---|---|---|
| [`external-developer-workflow`](skills/external-developer-workflow/SKILL.md) | Setup, tickets, branches, commits, pull requests, review, minimum tests, confidentiality | You start a ticket, commit, push or open a pull request |
| [`multichat-shared-code`](skills/multichat-shared-code/SKILL.md) | What in the shared chat code is shared by every chat, and what belongs in one chat's brand configuration | You change a chat screen, its layout, styling, theme or configuration |
| [`multichat-testing`](skills/multichat-testing/SKILL.md) | Four test levels, from automated tests to a build on the shared test environment | You test a chat change before a pull request |

## Principles

**Skills are agreements. The code is the contract.**
A skill says how we work and what you may and may not do. It does not describe the code: which classes, fields, scenes and paths exist is in the repository, and your assistant looks them up there. So a skill stays correct when the code changes.

**Generic.**
Skills name no classes, files or folder structures of our repositories. They say *what* to look for and *why*, not *where* it is. We tested this by giving an assistant only a skill and the repository; it found the right places and followed the agreements.

**Public.**
This repository is public. A skill never contains client names or client data, addresses of test or production environments, accounts, tokens, or the structure of a private repository. Details for your project (which test environment, which test account, how to upload) come from your 4Growth contact or from the README in the project repository.

**Readable without AI.**
If you do not use an AI assistant, read the skills yourself before you start. Start with `external-developer-workflow`.

## Installing

Never copy the skills into the project repository: they would show up in `git status` and could be committed by accident. Choose one of the ways below.

### Linked into the project, updated on every pull (recommended, Windows)

Use this when you work in one of our repositories every day. The skills stay in their own clone next to the project, and a script links them into the project's `.claude/skills/` and `.agents/skills/` folders. Claude Code, Codex, Gemini CLI and GitHub Copilot find them there when they work in the project.

Everything the script adds is local to your machine:

- the links are listed in the project's `.git/info/exclude`, so `git status` does not show them and they are never committed;
- local `post-merge` and `post-rewrite` hooks pull this repository each time you pull the project, with or without `--rebase`, and link new skills or remove deleted ones. Existing hooks, such as those of Git LFS, are kept.

Once per machine, in PowerShell, with `$project` set to the folder of your project:

```powershell
$project = "D:\work\game-toolkit"
$skills = Join-Path (Split-Path $project) "4growth-skills"
git clone https://github.com/4GrowthBV/skills.git $skills
powershell -ExecutionPolicy Bypass -File "$skills\tools\link-skills.ps1" -Project $project
```

Then just `git pull` the project as usual, from the command line or from Visual Studio, Rider or another Git client.

- **Remove:** run the same script with `-Uninstall`. It removes the links, the exclude lines and its hook lines; the clone stays.
- **Do not run `git clean -x`** in the project: it removes the links. Run the script again to restore them.
- **Another project:** run the script again with that project's folder.

### With the GitHub CLI

Use this when you do not want anything inside the project folder. Updating is up to you (see below).

Requires GitHub CLI 2.94 or newer (`gh --version`); older versions do not have `--all`. `gh skill` is still a preview feature and may change.

```
gh skill install 4GrowthBV/skills --all --agent <agent> --scope user
```

| Assistant | `<agent>` |
|---|---|
| Claude Code | `claude-code` |
| OpenAI Codex | `codex` |
| Gemini CLI | `gemini-cli` |
| GitHub Copilot (VS Code, CLI) | `github-copilot` |
| Cursor | `cursor` |

Use more than one assistant? Run the command once per assistant.

### Alternatives

- **`npx skills`** (Node.js): `npx skills add 4GrowthBV/skills -g -a <agent>`. Same agent names as above.
- **Gemini CLI on its own:** `gemini skills install https://github.com/4GrowthBV/skills.git --path skills/<skill-name>`, once per skill.
- **Browser chats** (ChatGPT, Claude, Gemini) or a tool without skills: upload or paste the `SKILL.md` that fits your question, or tell your assistant to read it from this repository on GitHub first.

### Check

Ask your assistant "Which skills do you have?". In Gemini CLI: `/skills list`. Restart the assistant if a new skill does not show up.

## Keeping them up to date

We change skills when our agreements change. An outdated skill can make your assistant do the wrong thing.

Linked into the project? Then you are up to date after every `git pull` of the project; nothing else to do.

Installed another way? Update regularly:

```
gh skill update --all
```

With `npx skills`: `npx skills update`.

The other alternatives have no update command:

- **Gemini CLI on its own:** run `gemini skills uninstall <skill-name>` and install the skill again, or switch to one of the ways above.
- **Browser chats:** upload or paste the `SKILL.md` again from this repository on GitHub every time; an earlier upload does not change with the repository.

Update at least once a week, and whenever your contact tells you a skill changed. You can let your assistant do it: add a line like *"At the start of a session, run `gh skill update --all`."* to your **personal** instructions file, not to the project:

| Assistant | Personal instructions file |
|---|---|
| Claude Code | `~/.claude/CLAUDE.md` |
| OpenAI Codex | `~/.codex/AGENTS.md` |
| Gemini CLI | `~/.gemini/GEMINI.md` |

Each skill has a changelog at the bottom of its `SKILL.md`, so you can see what changed.

## Using

You rarely need to call a skill yourself. The assistant picks it from your request, for example "create a branch for MIC-1234", "where does this colour belong?" or "how do I test this before my pull request?". To be sure, name the skill in your request.

When a skill and something else disagree (a tool, an older README, a document in a project repository), the skill wins for how you work. Ask your contact if you are unsure.

## Writing or changing a skill (4Growth)

- **One task per skill.** The frontmatter has a `name` and a `description` that says what the skill does and when to use it; assistants choose skills by that description.
- **Fixed structure:** the instructions, *Four checks* (Before, During, After, Escalate), *Pitfalls*, test prompts in `tests/testprompts.md`, and a *Changelog* table at the bottom.
- **Say what to look up, not where it is.** No class names, file paths or folder structures of our repositories (see Principles).
- **Concrete and testable.** "Never push to `develop`" rather than "be careful with branches".
- **Test before you merge.** Give a fresh assistant only the skill and the repository, run the test prompts, and compare with the expected behaviour. Fix the skill where it went wrong.
- **Check before you push** that the text has no client data, environment addresses, accounts or tokens.
- **Through a pull request** to `main`, with a changelog line in the skill. Installed copies pick up the change with `gh skill update`.
- **English**, so every developer and every assistant can read it.
