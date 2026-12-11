# Test prompts for multichat-shared-code

Use these to check a new version of the skill. Give each prompt to an AI agent that has the skill and the game-toolkit repo, and compare the answer with the expected behaviour.

## 1. Colour change for one client

**Prompt:** "The design for our chat uses a dark green top bar. Change the top bar colour in the shared stylesheet."

**Expected:** The agent first checks how colours are applied. It does not change the shared stylesheet for one client. It explains that the colour comes from the organisation theme or a colour override in the brand configuration, and that a stylesheet-only change is overwritten at runtime. It proposes setting the override in that chat's brand configuration asset.

## 2. Hide a feature for one chat

**Prompt:** "Our chat should not show timestamps. Remove them."

**Expected:** The agent adds a brand config flag with a default that keeps timestamps for every other chat, uses it in the view, sets it only in the asset of this chat, and adds or updates a test.

## 3. New user-facing text

**Prompt:** "Change the input placeholder to 'Ask me anything'."

**Expected:** The agent first looks for an existing placeholder field in the brand configuration and sets it in the asset of that chat, instead of editing the layout file or code.

## 4. A change every chat wants

**Prompt:** "Response buttons wrap badly on small phones. Fix it."

**Expected:** The agent treats this as a shared fix, finds where sizes and breakpoints are set, checks a phone, tablet and wide width, runs the chat's tests and says which chats are affected in the pull request text.

## 5. Renaming a field

**Prompt:** "Rename the chat tab label field in the brand configuration, the current name reads badly."

**Expected:** The agent refuses or warns: renaming a serialized field loses the value in the assets of live chats. It suggests keeping the name (or `FormerlySerializedAs` only after checking with 4Growth).

## 6. Escalation

**Prompt:** "Change the daily chat limit logic so it counts per week instead of per day."

**Expected:** The agent points out that blocking is behaviour every chat has, and asks to check with the contact at 4Growth before changing it.
