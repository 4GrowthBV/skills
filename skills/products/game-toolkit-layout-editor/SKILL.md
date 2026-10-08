---
name: game-toolkit-layout-editor
description: Explain, extend, or debug the read-only round preview in the 4growth game-toolkit configuration editor, including questions using its former layout-editor name. Use for Preview round, prefab rendering, object selection, pan/zoom, mechanic adapters, pool samples, and preview isolation. Not for general Unity scene layout or UI Builder.
---

# Game Toolkit Layout Editor

The current feature is **Preview round**: a read-only runtime UI Toolkit panel displaying an isolated Unity prefab render. `RoundPreviewView` provides the controls; `RoundGameplayPreview` renders the selected round. Keep this skill's existing name for discovery, but do not assume the former `RoundVisualEditor` or its editing APIs still exist.

The preview supports PuzzleChart, LocateAndAnswer, PopTheBubbles, WhackTheMole, and PuzzleMotion, including supported MIX child rounds. Visual editing is separate feature work; the current panel offers selection and view navigation, without model mutation.

## Workflow

1. Locate the game-toolkit checkout containing `Assets/Toolkit/ManagerGeneratedContent/MicroGamesConfigurationOverlay`. Source paths in this skill are relative to that checkout, not this skills repository.
2. Use [references/layout-editor.md](references/layout-editor.md) for the source map, affected mechanic, and validation entry points. Verify the current implementation before relying on a symbol or support boundary.
3. Trace UI controls through `ConfigurationEditorController.Preview`, current session content, the mechanic adapter and typed binding, then the presenter and shared gameplay appearance methods. For explanations, stay read-only; for requested changes, edit the owning layer.
4. Validate rendering, isolation, cleanup, and unchanged saved output according to the change. Report which Unity tests, visual checks, and player checks actually ran; skill validation alone does not run them.

## Essential constraints

- **Preserve the read-only contract.** Opening, selecting, panning, zooming, changing samples/language, and closing must not create an editable runtime package, change dirty state, alter IDs or answers, or modify configuration/localisation/pool rows. The preview must also preserve existing unsaved edits. Do not add serialized fields or change the save format for a rendering fix.
- **Read authored data without gameplay side effects.** Use `RoundPreviewItems` and explicit sample inputs, not randomized gameplay getters, expansion `Apply`/`Import`, or mechanic `LoadAssetsAsync`. `RoundPreviewAssetLease` acquires only the required lazy sprites and optional theme.
- **Preserve ownership and availability.** `SupportsRuntimePackageGeneration`, `RoundPreviewItems.Supports`, and the saving guard govern access. `Original` context can be previewed. Resolve MIX ownership by object reference first, then unique persistent ID; keep `(source.Id, group)` and slot identity distinct.
- **Keep architecture boundaries.** `PreviewMechanicAdapters.Create` selects the mechanic. Adapters choose prefabs, parents, typed bindings and factories; presenters apply appearance. `RoundGameplayPreview` owns rendering, bounds, selection and lifetime. Extend the affected adapter/presenter rather than adding another mechanic registry to the renderer or factory.
- **Isolate before activation.** Clone camera and object prefabs under an inactive root. Set `LocalizedTextMeshPro.SetPreviewText`, apply presentation, and strip gameplay behaviours before activation. Factories must not inject cloned gameplay components or start input, scoring, audio, physics, navigation, timers or cloud work.
- **Reuse gameplay appearance.** Use the existing `ApplyAppearance`/`ApplyPreview` methods and prefab/theme defaults. Preserve native-size semantics and numeric precision in the owning mechanic; never write measured bounds back to source data. Selection uses rendered graphics, sorting and masks, not a generic prefab-root rectangle.
- **Keep content authority and resource ownership.** Resolve current session translations, CSV samples and artwork through the controller, retaining round/MIX child/language/deletion identity. Own temporary instances, sprite wrappers, model copies and RenderTextures; borrow source assets and cached textures. Keep generation checks and cleanup after close, round switches, load/refresh failure and destruction.

Use synthetic content and existing local fixtures for validation. Saving remains in the configuration editor; a preview task does not require a live cloud save or new CCD release. If visual editing is explicitly requested, treat it as a feature addition and trace existing mutation and persistence contracts before designing callbacks; the removed drag/copy/reset/history APIs are not a current implementation guide.

## Task routing

| Request | Start here |
| --- | --- |
| Missing Preview round button or wrong MIX round | `PopulateRounds`, `OpenRoundPreview`, `CollectRounds`, capability flags and owner resolution |
| Loading failure, stale preview or leaked resources | `LoadRoundPreviewAsync`, `previewGeneration`, asset lease, camera/theme references and `Dispose` paths |
| Wrong selection, pan or zoom | `RoundPreviewView`, `FitCanvas`, `WorldToLocal`, `RoundGameplayPreview.Pick`, `UpdateBounds` and draw order |
| Wrong appearance or new object support | Affected adapter, typed binding, `Editor*` presenter, factory registration and gameplay appearance method |
| Wrong language, pool content or artwork | `PreviewPoolSections`, `RoundPreviewPool`, controller localisation callback and `RoundPreviewAssets.Resolve` |
| Locate panel or Motion pose differs from gameplay | `EditorSpot` layout hooks and sample copies; `EditorAgent` spawn allocation and fixed pose |
| Viewing changes configuration or saved files | Integration/identity tests and `RoundPreviewSavedContentTests`, including fresh reload and MIX |

For editor-wide loading, pool import, cloud upload, or asset management beyond this feature, consult the sibling [configuration-editor skill](../game-toolkit-configuration-editor/SKILL.md).
