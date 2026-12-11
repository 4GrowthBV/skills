---
name: multichat-testing
description: How to test a change to an AI chat built on shared chat code in a 4Growth Unity project, from fast to slow - automated tests, the chat in the Unity Editor without a backend, the chat in the Editor with a real backend and a test user, and a WebGL build on a shared test environment. Use before opening or updating a pull request that touches a chat, when asked to "test the chat", "check it in play mode", "test with a real user", or "put a build on the test environment".
---

# Testing a chat

Test from fast to slow. Most changes only need levels 1 and 2. Go further when your change depends on real data or on the browser.

| Level | What | When |
|---|---|---|
| 1 | Automated tests | Always, for any code change |
| 2 | Editor without a backend | Always, for anything you can see or click |
| 3 | Editor with a real backend | When the change depends on real messages, cards, onboarding or the organisation's colours |
| 4 | WebGL build on the test environment | When the change depends on the browser, the phone, the keyboard or the host page |

This skill does not name scenes, classes or files. Find them in the repository before you test, as described per level.

## Level 1. Automated tests

- Find the test assembly that belongs to the chat code (an `.asmdef` in a `Tests` folder next to it). An `.asmdef` with `"includePlatforms": ["Editor"]` holds EditMode tests; otherwise they are PlayMode tests.
- Run that assembly in the Unity Test Runner (*Window → General → Test Runner*). All tests must pass.
- Changed behaviour? Add or update a test next to the existing tests for the part you changed.

## Level 2. The chat in the Editor without a backend

No account or token needed.

1. Find the chat's own test scene: a scene in or near the shared chat folder that starts the chat with a mock backend. Search for scenes in that folder and for classes with `Mock` in the name.
2. See which mock modes or data the scene offers (for example a normal session, the end of a programme, a crisis route) and pick the ones your change affects. The scene may be saved with a mode that is not the normal session; switch it only while testing and do not save.
3. Enter Play mode and walk through what you changed.
4. Check three window sizes in the Game view: a phone in portrait, a tablet, and a wide screen. Find the breakpoints in the code and test just below and above them.
5. **Check a second brand.** Find which brand configuration the test scene uses. It is often a real client's asset in a content folder: do not change it. Make a temporary copy (or a new brand configuration) with other colours, logo and labels, set the copy in the scene, and play again. Nothing of the first brand may show.
6. Read the console: no new errors or warnings.

Afterwards: do not save the scene, and do not commit the temporary brand configuration.

## Level 3. The chat in the Editor with a real backend

The chat then talks to a real backend and a real AI, as a real test user. You need two things from your 4Growth contact:

- **a token (JWT) of a test user** for the right chat and environment. It is valid for a limited time (hours). You cannot create it yourself;
- **the name of the Unity Services environment** that belongs to that token.

Steps:

1. Build target **WebGL** (*File → Build Profiles*). Never Standalone.
2. Find the scene that starts a game or chat in WebGL, and the component in it where a test token can be pasted. Search the code for fields with `JWT` or `Payload` in the name; the `[SerializeField]` attribute and a tooltip are often on the lines above the field, so search the field name itself. Ask your contact if you cannot find it.
3. *Edit → Project Settings → Services → Environments*: choose the environment your contact named. If it does not match the token, login works but saving messages fails. Saving can also fail when the token has expired; read the exact log line before you change anything.
4. Paste the token in that field, enter Play mode, wait until the chat has loaded, and test.

Rules:

- **A token is a key to a real account.** Never save the scene with the token in it, and never put a token in a commit, pull request, ticket, chat message or AI prompt. Was a token pasted into a chat or prompt anyway? Treat it as leaked and ask your contact for a new one.
- **Do not commit the Services environment setting.** Set it back after testing.
- Every message goes to the real AI and is stored with the test user. Do not send messages about crisis, self-harm or violence unless that is exactly what you are testing and your contact agreed.
- After testing: exit Play mode, clear the token field, and check with `git status` that the scene and the project settings are unchanged.

## Level 4. A WebGL build on the test environment

Some chats have their own build tool in the Unity menu *Tools*, with a README. Find the menu item in the code (search for `MenuItem("Tools/`), then search the repository for the README that belongs to it; it is often in a top-level `Tools` folder rather than next to the script. Follow that README for building and uploading.

These agreements apply to every chat, and **win over anything a build tool or README says** (some tools are written for 4Growth's own developers and tell you to upload to production):

- **Ask your contact first** which test environment and which test chat you may use. Some test chats are reserved for automated tests.
- **Name the build after your ticket**, for example by adding `_MIC-<number>` to the proposed folder name. Then everyone can see which build is there, and you overwrite nothing.
- **The test environment is shared.** Usually one build is active at a time. Tell the other developers on the project when you put a build there.
- **Production goes through 4Growth**, only after the client has approved. Never upload to production yourself.
- **A change to a brand configuration is content, not code.** It reaches the app through a content update, not through a new build. Ask your contact how and when that happens.

Test on real devices for anything with the keyboard, scrolling, orientation or the host page: at least one iPhone and one Android phone, in portrait.

## Four checks

- **Before:** Which levels does this change need? Did you find the test assembly and the test scene? For level 3: a token and the environment name from your contact? For level 4: a ticket number for naming the build?
- **During:** Two brands and three sizes checked at level 2? No token saved in a scene? Environment setting not committed? No sensitive test messages?
- **After:** In the pull request: which levels you ran, on which devices or sizes, and before/after screenshots. Scene, settings and temporary assets set back (`git status`).
- **Escalate:** Ask your contact when the token does not work, when a build needs to go to production, when you need content changed, or when a test needs a crisis conversation.

## Pitfalls

- Testing only in the test scene with one brand: a change can look right there and be wrong for another chat.
- Wrong Unity Services environment for the token: everything seems to work until a message is saved.
- A saved scene with a token in it, committed by accident. Always check `git status` before you commit.
- A screenshot with real names or messages in it in a pull request. Use a test user and test texts.
- A build that works in the Editor but not in the browser: WebGL behaves differently (keyboard, memory, fonts). Level 4 catches that.

## Test prompts

See `tests/testprompts.md`.

## Changelog

| Date | Version | Change |
|---|---|---|
| 11-12-2026 | 0.3 | After a test round with an agent: how to recognise EditMode tests, test scene saved with another mock mode, use a copy of the brand configuration, how to find the token field and the build tool README, expired tokens, leaked tokens, agreements win over tool instructions. |
| 11-12-2026 | 0.2 | Generic: no scene, class, field or file names of the repository; the agent finds them per level. |
| 11-12-2026 | 0.1 | First draft (MIC-4869): four test levels, rules for tokens and environments, agreements for the shared test environment. |
