---
name: game-toolkit-layout-editor
description: Explain, extend, or debug the round previewer and layout editor opened by Edit round / Preview round in the 4growth game-toolkit configuration editor. Use for its gameplay-rendered canvas, prefab isolation, mechanic adapters, object inspector, dragging, field allowlists, pool samples, multi-language text editing, copy/restore, undo/redo, and layout persistence. Not for general Unity scene layout or UI Builder.
---

# Game Toolkit Layout Editor

Work from the runtime UI Toolkit `RoundPreviewView` inside the MicroGames configuration overlay. `RoundGameplayPreview` renders the selected round through isolated gameplay prefabs into a 1920 x 1080 `RenderTexture`; when the round may be written, the same panel edits its existing layout and text data. It is not a Unity `EditorWindow` and not a running gameplay simulation.

The preview supports PuzzleChart, LocateAndAnswer, PopTheBubbles, WhackTheMole, and PuzzleMotion, including supported MIX child rounds. The button reads **Edit round** when the round may be written and **Preview round** otherwise (for example in `Original` context).

## Workflow

1. Locate the game-toolkit checkout containing `Assets/Toolkit/ManagerGeneratedContent/MicroGamesConfigurationOverlay`. Source paths in this skill are relative to that checkout, not this skills repository.
2. Start from the source map below. Use [references/layout-editor.md](references/layout-editor.md) for session, rendering, per-mechanic, text, copy/restore and test details. Verify the current implementation before relying on a name.
3. For rendering, trace the control through `ConfigurationEditorController.Preview.cs`, the session content, the mechanic adapter and typed binding, then the presenter and shared gameplay appearance methods. For edits, trace the control through its `RoundPreviewView.EditActions` callback, the controller method in `ConfigurationEditorController.Layout.cs` / `.LayoutCopy.cs`, the owning round/localisation/pool data, and the save path or gameplay consumer. For explanations, stay read-only; for requested changes, edit the owning layer.
4. Validate with the test entry points below. A changed preview does not prove persistence or gameplay parity. Report which Unity tests, save/reload checks, visual checks, and player checks actually ran; skill validation alone does not run them.

## Source map

Let `Overlay` mean `Assets/Toolkit/ManagerGeneratedContent/MicroGamesConfigurationOverlay`; the sources below live in `Overlay/Scripts`.

| Source | Responsibility |
| --- | --- |
| `ConfigurationEditorController.Preview.cs` | `OpenRoundPreview`, `LoadRoundPreviewAsync` (wires `EditActions`), `CloseRoundPreview`, preview cameras per mechanic, `PreviewPoolSections` |
| `ConfigurationEditorController.Layout.cs` | Edit gates, runtime isolation (`PrepareRoundLayout`), `TryChangeRoundLayout*`, `LayoutHistory`, text ownership and `TryChangeRoundLayoutText` / `RoundLayoutReadOnlyText` |
| `ConfigurationEditorController.LayoutCopy.cs` | `RoundLayoutCopySources`, `TryCopyRoundLayout`, `RequestResetRoundLayout` (Restore layout) |
| `RoundPreviewView*.cs` | Toolbar, canvas, pan/zoom, drag, inspector (`RebuildInspector`, `AddTextLanguages`); `.Motion`, `.Bubbles`, `.Legend`, `.Split` partials |
| `RoundLayoutMutation*.cs` | `Supports`, `AllowedFields`, `TryPrepare*`, `Snapshot`, copy preflight, mole and motion rules |
| `RoundPreviewItems.cs` | `CollectRounds` (incl. MIX children), `CollectItems`, `CollectSlots`, `ToCanvas` |
| `RoundGameplayPreview*.cs`, `*PreviewAdapter*.cs`, `PreviewObject.cs`, `PreviewIsolation.cs`, `Editor*.cs` presenters | Gameplay prefab rendering per mechanic, picking, bounds, drag rendering, stripping gameplay behaviours |
| `RoundPreviewPool.cs`, `RoundPreviewAssets.cs`, `RoundPreviewAssetLease.cs` | Pool samples, cached image lookup, theme/asset loading and release |

## Essential constraints

- **Viewing changes nothing.** Opening, selecting, panning, zooming, changing language/part/sample and closing must not create an editable runtime package, change dirty state, alter IDs or answers, or modify configuration, localisation or pool rows. Existing unsaved edits survive. Only an accepted edit through the controller writes.
- **Read authored data without gameplay side effects.** Use `RoundPreviewItems` and explicit sample inputs, not randomized gameplay getters, expansion `Apply`/`Import`, or mechanic `LoadAssetsAsync`. `RoundPreviewAssetLease` acquires only the required lazy sprites and optional theme.
- **Keep architecture boundaries.** `PreviewMechanicAdapters.Create` selects the mechanic. Adapters choose prefabs, parents, typed bindings and factories; presenters apply appearance. `RoundGameplayPreview` owns rendering, bounds, selection and lifetime. Extend the affected adapter/presenter rather than adding another mechanic registry.
- **Isolate before activation.** Clone camera and object prefabs under an inactive root. Set `LocalizedTextMeshPro.SetPreviewText`, apply presentation, and strip gameplay behaviours (`PreviewIsolation.Strip`) before activation. Factories must not inject cloned gameplay components or start input, scoring, audio, physics, navigation, timers or cloud work.
- **Reuse gameplay appearance.** Use the existing `ApplyAppearance`/`ApplyPreview` methods and prefab/theme defaults. Never write measured preview bounds back to source data. Selection uses rendered graphics, sorting and masks, not a generic prefab-root rectangle.
- **Keep content authority and resource ownership.** Resolve current session translations, CSV samples and artwork through the controller, retaining round, MIX child, language and deletion identity. Own temporary instances, sprite wrappers, model copies and RenderTextures; borrow source assets and cached textures. Keep generation checks and cleanup after close, round switches, load/refresh failure and destruction.
- **Preserve the data model.** Layout edits write existing serialized fields on the runtime round and value objects through `RoundLayoutMutation.TryPrepare*` and its `Change`. Extend `AllowedFields` and the gameplay consumers when needed; do not add a parallel layout document or change the save format for a rendering fix.
- **Preserve round ownership and identity.** `PrepareRoundLayout` clones the runtime package with `RuntimeMissionPackageClone.Create(…, RoundLayoutMutation.Supports)` before the first edit, so only supported rounds are isolated; persistent GUIDs stay intact and the template is never written. Within a round, every representation of the same ID gets the edit; stage membership is separate.
- **Keep the editability gates.** `RoundPreviewItems.Supports` decides whether a round gets the button. Writes need `RoundLayoutMutation.Supports` plus `CanChangeRoundLayout`: not saving, session open, not `Original`/`None` context, runtime package generation on the mission and its MIX owner, round not disabled.
- **Respect coordinates and field types.** Authored positions are centre-origin with Y up (`RoundPreviewItems.ToCanvas`); pointer input goes through `canvas.WorldToLocal` and `RoundGameplayPreview.TryGetPositionDelta`. Keep `Vector2` versus `Vector2Int` storage. A `(0, 0)` size means native size only where `RoundLayoutMutation.UsesNativeSize` says so, and switching to or from it needs both dimensions.
- **Keep history at the controller.** Route every mutation through the `TryChangeRoundLayout*` methods so `CaptureRoundLayout`/`RecordRoundLayout` record it. A history entry holds the field `Snapshot` plus the round's text in every language, so undo/redo restores text too. Slider gestures merge into one entry. Closing the preview keeps session changes; Save in the main configuration editor persists them.
- **Text: every language at once.** For a text object `AddTextLanguages` shows one row per language (badge plus own field). Writable rows commit per language through `EditActions.ChangeText` → `TryChangeRoundLayoutText`, which writes `localisationData` and calls `SetLocalisation`; the key is never rewritten. A key is writable only when `RoundLayoutTextKeys` finds no other consumer. Shared text and text of a disabled object show every language read-only via `RoundLayoutReadOnlyText`, with the reason from `RoundLayoutTextLock`; pool, functional and untranslated text show one disabled field.
- **Focus between language fields.** A commit rebuilds the inspector. `pendingTextFocus` (set on `FocusOutEvent` towards another language field) and `RestoreTextFocus` put the focus back on that field after the rebuild, unless the user moved elsewhere. `RebuildInspector` consumes the target first; keep `ForgetTextFocus` on loading, errors and round switches.
- **Preview language is preview only.** The "Preview language" dropdown steers the rendered preview and the pool sample, not which language is edited. It is hidden when there is one language.
- **Separate pool samples from edits.** "Pool sample" content is temporary and never written to CSV rows. Pool-owned text and complex LocateAndAnswer positions are edited in the Random Pool tab.
- **Copy/restore only layout.** `TryPrepareCopy` preflights compatibility before any write. Copy and Restore layout keep content, images, answers, IDs and enabled states. Restore uses the matching template round, the confirmation modal and history, and still needs Save.

Use synthetic content and existing local fixtures. Persistence tests should use the existing in-memory fixtures unless the task includes a live cloud save; a preview task does not need a new CCD release.

## Task routing

| Request | Start here |
| --- | --- |
| Missing Edit round / Preview round button or wrong MIX round | `PopulateRounds` → `AddRoundPreviewButton`, `RoundPreviewItems.Supports`/`CollectRounds`, `CanChangeRoundLayout`, context and deleted state |
| Loading failure, stale preview or leaked resources | `LoadRoundPreviewAsync`, `previewGeneration`, asset lease, camera/theme references and `Dispose` paths |
| Wrong appearance or new object support | Affected adapter, typed binding, `Editor*` presenter, factory registration and gameplay appearance method |
| Wrong position, drag, size, or selection | `RoundPreviewItems.CollectItems`/`CollectSlots`, `RoundGameplayPreview.Pick`/`TryGetBounds`, `TryStartDrag`/`FinishDrag`, the mechanic adapter |
| Missing inspector field or new mechanic support | `RoundLayoutMutation.AllowedFields`/`TryPrepare`, `RebuildInspector`, serialization/apply, the gameplay renderer |
| Wrong or read-only text | `AddTextLanguages`, `RoundLayoutTextKeys`, `RoundLayoutTextLock`, `RoundLayoutReadOnlyText`, `TryChangeRoundLayoutText` |
| Wrong language, pool sample or artwork | `PreviewPoolSections`, `RoundPreviewPool`, the controller localisation callback, `RoundPreviewAssets.Resolve` |
| Locate panel or Motion pose differs from gameplay | `EditorSpot` layout hooks and sample copies; `EditorAgent` spawn allocation and fixed pose |
| Copy/restore/undo leaks into other rounds | `PrepareRoundLayout`, `GetRoundLayoutHistory`, `TryPrepareCopy`, `RoundLayoutTemplate` |
| Viewing changes configuration or saved files | `RoundPreviewIntegrationTests`, `RoundPreviewIdentityTests`, `RoundPreviewSavedContentTests` (fresh reload and MIX) |
| Layout looks right but reload loses it | `BuildMicroGameContentAsync`, `MicroGameConfigurationManager.SetContent`, the configured serializer, mechanic `Apply`, MIX ownership |

## Validation

- EditMode tests in `Overlay/Tests/Editor`: `RoundLayoutMutationTests` (partials, incl. `RoundLayoutCopyTests.cs`), `RoundPreviewIntegrationTests` (text block in `RoundPreviewIntegrationTests.Text.cs`), `RoundPreviewSavedContentTests`, `PresentationRegressionTests`, and the per-mechanic `RoundPreview*Tests`. PlayMode: `RoundPreviewPlayModeTests` and `RoundPreviewSmoke`.
- **Tools > MicroGames Configuration > Run Preview EditMode Tests** writes `Library/TestResults/PreviewStep6.xml`; **Run Full Test Suite** writes `Library/TestResults/ConfigurationOverlay.xml`; **Run PlayMode Visual Workflow** writes `Library/TestResults/ConfigurationOverlay.PlayMode.xml`.
- EditMode render fixtures write images under `Temp/RoundPreviewValidation`. For visual changes, look at the rendered result, including inspector clipping, the language rows and the dark theme.
- For behaviour changes, verify edit → close/reopen → save/build → fresh apply with synthetic data. Do not claim Unity tests ran based on static checks.

For editor-wide loading, pool import, cloud upload, or asset management beyond this feature, consult the sibling [configuration-editor skill](../game-toolkit-configuration-editor/SKILL.md).
