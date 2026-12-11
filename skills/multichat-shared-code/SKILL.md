---
name: multichat-shared-code
description: How to change the shared AI chat code in a 4Growth Unity project without breaking other chats. Explains how to tell what is shared by every chat and what belongs to one client or brand, how to find where the per-client part lives, and what to check before opening a pull request. Use when building or restyling a chat screen, adding a chat feature, changing the chat's layout, stylesheet, theme or brand configuration, or reviewing a pull request that touches the shared chat code.
---

# Shared chat code

In 4Growth's Unity projects several AI chats, for different clients, run on the same shared chat code. A change made for one chat lands in all of them.

This skill helps you decide, for each change, whether it belongs in the shared code or in the configuration of one chat. It does not describe the code itself: look that up in the repository before you change anything (see "Find your way first").

## The one rule

**Shared code stays neutral. Anything that differs per client goes through the chat's brand configuration.**

A change is neutral when another client, with other colours, another logo, other texts and another language, could use it unchanged.

## Find your way first

Before you change anything, find these in the repository and write them down for yourself. Search the code; do not guess.

1. **The shared chat code**: the folder with the chat's views, layout files (UXML) and stylesheets (USS) that more than one chat uses.
2. **The per-chat configuration**: a ScriptableObject type that holds a chat's name, images, labels, feature switches and colour overrides. Search for `ScriptableObject` and `CreateAssetMenu` in the chat code. Find which assets of that type exist and which chat each one belongs to; they usually live in a client's content folder, not in the shared folder.
3. **How a chat gets its configuration**: follow where that configuration type is loaded and bound when a chat starts.
4. **How colours are applied**: check whether colours come only from the stylesheet, or are also set from code at runtime (for example from the organisation's data). In UI Toolkit, inline styles set from code win over USS.
5. **Where sizes and breakpoints are set**: stylesheet, code, or both.
6. **The tests**: the test assembly for the chat code, and any test scene or mock backend that runs the chat without a server.

Not sure what you found is right? Ask your contact at 4Growth before you build on it.

## Deciding where a change goes

Ask, in this order:

1. **Would every chat want this?** Yes: shared code. Not sure: treat it as per chat.
2. **Is it a colour?** Use the existing theme roles (primary, accent, background, text, and so on). If colours are applied from code, a change in the stylesheet alone is overwritten at runtime. Need a new role? Add it everywhere colours flow (the configuration, the place that merges organisation colours, the place that applies them), with a default that keeps today's look.
3. **Is it a text the user sees?** If it can differ per client or language, it belongs in the brand configuration, with today's text as default. Do not add new hardcoded texts to layout files or code.
4. **Is it an image (logo, avatar, mascot, thumbnail)?** A field on the brand configuration, with "none" as a valid value.
5. **Is it showing, hiding or switching a feature (timestamps, mascot, onboarding view, menu buttons)?** A switch on the brand configuration whose default keeps the current behaviour for every other chat.
6. **Is it a size or breakpoint?** Change the shared value only if it is right for all chats. A brand-specific size is a brand configuration field.

Check first whether the brand configuration already has a setting for what you need. Often it does.

**Defaults matter:** a new field's default must reproduce the current behaviour, so existing chats do not change when their asset is not updated. **Never rename an existing serialized field** of the brand configuration: the assets of live chats would lose their value. Changing the *value* in an asset is fine; renaming the *field* in code is not. If a rename is really needed, it goes with `[FormerlySerializedAs]` and only after your contact agreed.

**Brand configuration assets are content.** They usually live in a content folder that is published separately from the app (for example through Unity Cloud Content Delivery). So:

- a changed value reaches users through a content update, not a build;
- a new field needs code, so it only works in an app build that contains that code, and older apps may not be able to load the new asset;
- the client's assets are not yours to change. Ask your contact before you edit one; for testing, use a temporary copy (see `multichat-testing`).

## Examples

**Good:** a client wants rounder corners, and the brand configuration has a corner radius setting. Set it in that client's asset (with your contact's OK, as a content update). No code change.

**Good:** a client wants to hide timestamps. Add a `showTimestamps` switch (default `true`) to the brand configuration, read it where timestamps are built, and set it to `false` only in that client's asset.

**Not good:** changing the default colours in the shared stylesheet to one client's palette. Other chats pick up that palette, and where colours are applied from code the change has no effect.

**Not good:** deleting theme code because one design does not need it. Other chats depend on it for their own colours.

**Not good:** replacing a label by a client's word directly in the shared layout file. Use (or add) a label field on the brand configuration.

## Known debt (do not add to it)

The shared code is not fully neutral yet. Expect to find hardcoded texts in one language, client-specific text in a shared layout file, hardcoded colours in the stylesheet and hardcoded sizes in code. Leave these alone unless your ticket is about them, and do not copy the pattern.

## Testing before a pull request

See the skill `multichat-testing`. At minimum: the chat's tests are green, and you looked at the chat with two different brand configurations and at widths just below and above each breakpoint you found in the code, plus a phone in portrait.

Look at your diff for client names, hardcoded colours, new hardcoded texts and renamed serialized fields.

Branches, commits and pull requests: see `external-developer-workflow`.

## Four checks

- **Before:** Is there a ticket? Did you find the shared folder, the brand configuration, how colours are applied and the tests ("Find your way first")? Is this change for one client or for all?
- **During:** Per change: shared or brand configuration? New fields have a default that keeps today's behaviour? No serialized field renamed? Code follows the style rules in the repository?
- **After:** Tests green, chat checked with two brands and three sizes, temporary assets and scene changes not committed, the pull request says which chats are affected and how you tested.
- **Escalate:** Ask your contact at 4Growth before you change behaviour every chat has (limits, opening hours, crisis handling, rules), remove or rename a brand configuration field, or when a design cannot be built without making the shared code client-specific.

## Pitfalls

- A colour changed only in the stylesheet "does nothing", because code overwrites it at runtime.
- A new brand configuration field without a sensible default changes every live chat the moment the build ships.
- Testing with one brand only: a change can look right there and be wrong for another chat.
- Host-page scripts and a client's content folder are not shared code. Changes there do not need to be neutral, but their logic does not belong in the shared chat code either.

## Test prompts

See `tests/testprompts.md`.

## Changelog

| Date | Version | Change |
|---|---|---|
| 11-12-2026 | 0.3 | After a test round with an agent: brand configuration assets are content (content update, new fields need a build, ask before editing a client's asset), value versus field rename and `[FormerlySerializedAs]`, test widths around the breakpoints. |
| 11-12-2026 | 0.2 | Generic: no class names, fields, scenes or paths of the repository. The agent looks them up itself ("Find your way first"). Architecture reference removed. |
| 11-12-2026 | 0.1 | First draft (MIC-4869): shared versus per chat, decision steps, examples, known debt, testing, four checks. |
