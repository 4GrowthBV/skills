---
name: external-developer-workflow
description: Working agreements for developers outside 4Growth who work in the game-toolkit Unity repo. Covers tickets, branches, commits, keeping up with develop, pull requests, review, the minimum tests before a pull request, files Unity changes by itself, and confidentiality. Use when starting a ticket, creating a branch, committing, pushing, opening or updating a pull request, or when unsure what you may do in the repo.
---

# Working in game-toolkit as an external developer

You work in a 4Growth repository. 4Growth reviews and merges everything, and is responsible for releases. These agreements let you build and test as much as possible yourself, while 4Growth keeps an eye on what reaches players.

Your contact at 4Growth is the person who gave you access. "Ask your contact" below means: send them a message before you go on.

## 0. Setup

- **Windows only.** The project is developed and supported on Windows. On macOS the project does not open cleanly (package errors when importing); 4Growth supports Windows only.
- **Unity version:** the exact version in `ProjectSettings/ProjectVersion.txt` (`m_EditorVersion`), installed through Unity Hub with the modules **WebGL**, and **Android** or **iOS** only if your work needs them. Do not upgrade the project to another Unity version.
- **Git:** any client is fine (command line, Visual Studio, Git Extensions). Use your own GitHub account; 4Growth adds it to the repository.
- **Node.js 18 or newer** if you use a project build tool under `Tools/` that needs it; its README says so.

## 1. Before you start

- **Every piece of work has a Jira ticket** (`MIC-<number>`). No ticket yet? Ask your contact; they create one. Never make up a number.
- Read the ticket. Unclear what is expected, or how far the change reaches? Ask before you build.
- Is there already a branch or pull request for this ticket? Check with `git fetch origin`, `git branch -r | grep MIC-<number>` and the pull requests on GitHub. Continue there.
- Is your checkout on the branch of another ticket? Do not commit there. Commit or stash that work first, or ask the developer what should happen with it.
- The repository may refer to internal 4Growth skills or documents you do not have. For how you work in the repository, this skill is your source.

## 2. Branches

- Start from the latest `develop`: `git fetch origin` and branch from `origin/develop`.
- Name: `feature/MIC-<number>_<short_description>` for new work, `bugfix/MIC-<number>_<short_description>` for a fix. Lower case, words joined with `_`.
- **Never push to `develop`, `main` or `content`.** Push only to your own branch.
- Merge `develop` into your branch regularly, at least once a week and before you ask for review. A branch that is far behind is hard to review and to merge.
- You do not use `main` (releases) or `content` (game content that goes live directly). If your work seems to need them, ask your contact.

## 3. Commits

- Format: `<type>(MIC-<number>): <subject>`
  - type: `feat`, `fix`, `refactor`, `style`, `test`, `docs`, `perf` or `chore`
  - subject: English, imperative, lower case, no full stop. Example: `feat(MIC-1234): add avatar to user bubbles`
- One logical change per commit. Stage files by name and look at the staged diff before you commit.
- Commit under your own name and email (`git config user.name`, `git config user.email`). A co-author line that your AI assistant adds is fine.
- A merge commit from `develop` may keep Git's default message.
- Move or rename an asset together with its `.meta` file (`git mv`), so the GUID stays the same.

### Files Unity changes by itself

Opening the project, entering play mode, switching platform or building changes files you did not mean to change: Addressables settings, project and build settings, scripting defines, solution files, logs, loose `.meta` files of packages. **Do not commit these** unless your ticket is about them. When in doubt, leave the file out and mention it in the pull request.

Leave them unstaged. Setting them back (`git restore <file>`) throws the change away; that is usually fine, but ask the developer first if you did not make the change yourself.

## 4. Pull requests

- **Open a draft pull request early**, to `develop`. Your contact can then follow along and give feedback before you go too far. Mark it ready for review when the work is done and tested.
- **One part per pull request.** For example the chat bubbles first, then the onboarding screen. Small pull requests are reviewed faster.
- Title: the same format as a commit.
- Description:
  - the ticket;
  - what works differently now;
  - how you tested it (see section 5);
  - a screenshot or short video **before and after** for anything visible;
  - what still has to happen outside the repo (content, settings, a build).
- **4Growth reviews every pull request.** Nothing goes to `develop` without review.
- **You do not merge.** Your contact merges after review.
- Process review comments in new commits on the same branch; do not force-push over a branch someone is reviewing.

## 5. Testing before a pull request

There is no CI that runs the tests. Your local test is the only check before review.

| Change | Minimum |
|---|---|
| Everything | The project compiles without errors; the console stays clean |
| Code | The EditMode tests of the assembly you changed are green in the Unity Test Runner |
| UI or flow | You looked at it in play mode, on the target it is for |

- Supported targets are **WebGL, Android and iOS** only. Do not use Standalone, not even to test: the app does not start there.
- Do not switch the build target unless your test needs it; it takes long.
- Say honestly in the pull request what you did and did not test.

For the shared chat code, see also the skills `multichat-shared-code` and `multichat-testing`. All these skills are in 4Growth's skills repository (`4GrowthBV/skills` on GitHub), each in its own folder under `skills/`.

## 6. Code style

The style rules are in `CLAUDE.md` in the root of game-toolkit, in Dutch. They apply to every new or changed line, whether you use an AI assistant or not. Do not rewrite existing code for style in a feature pull request. Not reading Dutch? Have them translated, or ask your contact.

## 7. Confidentiality

- Do not fork, copy or share the repository, or parts of it, with anyone outside the agreement.
- Never put passwords, API keys, tokens, keystores or personal data in commits, pull requests, tickets or chat messages. This includes test tokens and test accounts.
- Signing files, keys or secrets you come across in the repository are not for you: do not open, copy or use them.
- Someone pasted a token or password into a chat or AI prompt? Treat it as leaked and ask your contact for a new one.
- Do not paste repository code into AI tools that may train on it or share it. Use an AI assistant only under an account that keeps your code private.
- When your work is finished, delete the repository and every local copy from your computer. 4Growth then removes your access.

## Four checks

- **Before:** Windows and the project's Unity version? Is there a ticket? Is your branch made from the latest `develop`? Do you know which parts of the app your change touches?
- **During:** Commits in the right format, under your own name? No files committed that Unity changed by itself? No secrets in code or commits? `develop` merged in recently?
- **After:** Compiles, console clean, tests green, checked in play mode? Draft pull request to `develop` with what changed, how tested and before/after screenshots? Not merged yourself?
- **Escalate:** Ask your contact when there is no ticket, when the work needs `main`, `content`, a release or a production change, when the design needs changes to shared code used by other clients, or when you are stuck for more than half a day.

## Pitfalls

- Committing project settings or Addressables files that Unity changed while you worked. Review every staged file.
- A branch that is months behind `develop`: merge it in before review, not after.
- A pull request with five features in it: split it.
- A screenshot with a real user's name or messages in it: use a test user, or blur it.

## Test prompts

See `tests/testprompts.md`.

## Changelog

| Date | Version | Change |
|---|---|---|
| 11-12-2026 | 0.2 | After a test round with an agent: how to find an existing branch, what to do on another ticket's branch, this skill wins over internal references, `perf` and `chore`, AI co-author line and merge commits, leaving Unity-changed files unstaged, where the other skills are, style rules in Dutch, signing files and leaked tokens. |
| 11-12-2026 | 0.1 | First draft (MIC-4869), from the agreements mailed to external developers on 01-12 and 11-12-2026 and the relevant parts of 4Growth's internal workflow. |
