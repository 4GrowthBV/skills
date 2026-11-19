# Round preview and layout editor implementation guide

Paths are relative to the game-toolkit Unity checkout. Rendering sections were inspected on 2026-10-08 (commit `442a6bb2af8cccea8aa1d45ff5c33422ddab9f71`); editing and text sections describe the implementation after MIC-4668 (text in every language), inspected on 2026-11-19. Verify the current source when making a change. The former `RoundVisualEditor`, its mappings and setters no longer exist; editing now runs through `RoundPreviewView.EditActions`, the controller's `TryChangeRoundLayout*` methods and `RoundLayoutMutation`. Dialog rounds are not supported.

## Source map

Let `Overlay` mean `Assets/Toolkit/ManagerGeneratedContent/MicroGamesConfigurationOverlay`, `Content` mean `Assets/Toolkit/ManagerGeneratedContent`, and `Mechanics` mean `Assets/Toolkit/Mechanics`.

| Source | Responsibility |
| --- | --- |
| `Overlay/Scripts/ConfigurationEditorController.Preview.cs` | Opening/closing, async generation guards, asset lease, current session content, theme/camera selection, preview construction and the `RoundPreviewView.EditActions` wiring |
| `Overlay/Scripts/ConfigurationEditorController.Layout.cs` | Edit gates (`CanChangeRoundLayout`), isolation (`PrepareRoundLayout`), `TryChangeRoundLayout*`, `LayoutHistory`, text ownership (`RoundLayoutTextKeys`, `RoundLayoutTextLock`, `RoundLayoutReadOnlyText`) and `TryChangeRoundLayoutText` |
| `Overlay/Scripts/ConfigurationEditorController.LayoutCopy.cs` | `RoundLayoutCopySources`, `TryCopyRoundLayout`, `RoundLayoutTemplate`, `CanResetRoundLayout`, `RequestResetRoundLayout` |
| `Overlay/Scripts/ConfigurationEditorController.cs` | `PopulateRounds`, event wiring, configuration/localisation/pool/asset authority, save and destruction |
| `Overlay/Scripts/ConfigurationEditorView.cs` | `OnPreviewRound`, `AddRoundPreviewButton`, hiding/restoring the main editor |
| `Overlay/Scripts/RoundPreviewView.cs` | Dynamic UI Toolkit controls, preview language/part/sample selection, object list, selection outline, pan/zoom and rebuild/disposal |
| `Overlay/Scripts/RoundPreviewView.Editing.cs` | `EditActions`, Undo/Redo/Restore layout/Use custom positions, advanced copy, `RebuildInspector`, `AddTextLanguages`, text focus, dragging |
| `Overlay/Scripts/RoundPreviewView.Motion.cs`, `.Bubbles.cs`, `.Legend.cs`, `.Split.cs` | Spawn-rule panel and destination marker, bubble area, legend area, resizable panes |
| `Overlay/Scripts/RoundLayoutMutation.cs` (+ `.Copy`, `.History`, `.Mole`, `.Motion`) | `Supports`, `AllowedFields`, `TryPrepare`, `TryPrepareSlot`, `TryPrepareCustomPositions`, `TryPrepareExclusion`, `TryPrepareCopy`, `Snapshot`, validation |
| `Overlay/Scripts/RoundPreviewItems.cs` | Supported types, authored item collection, stage/slot identity, generated placement positions and MIX owner resolution |
| `Overlay/Scripts/RoundGameplayPreview.cs` | Inactive scene root, camera/RenderTexture, render cycle, bounds, picking, refresh and resource lifetime |
| `Overlay/Scripts/RoundGameplayPreview.Samples.cs` | Transient `LocateSpotSample` and `PlacementSample` inputs |
| `Overlay/Scripts/PreviewMechanicAdapter.cs` | `IPreviewMechanicAdapter`, sole mechanic dispatch in `PreviewMechanicAdapters.Create`, and `PreviewSceneBuilder` |
| `Overlay/Scripts/PuzzleChartPreviewAdapter.cs`, `LocatePreviewAdapter.cs`, `PlacementPreviewAdapters.cs`, `MotionPreviewAdapter.cs` | Mechanic-specific prefab/parent choice, object construction and typed bindings |
| `Overlay/Scripts/EditorPreviewObject.cs`, `Installer.cs` | Presenter lifecycle, inactive clone factory and typed Zenject factory registration |
| `Overlay/Scripts/EditorImage.cs`, `EditorText.cs`, other `Editor*.cs` presenters | Shared gameplay appearance calls and composite-object presentation |
| `Overlay/Scripts/PreviewObject.cs`, `PreviewIsolation.cs` | Per-object bindings/resources, owned-versus-borrowed content and removal of gameplay behaviours |
| `Overlay/Scripts/RoundPreviewPool.cs`, `RoundPreviewAssets.cs`, `RoundPreviewAssetLease.cs` | CSV/localisation samples, cache lookup and lazy asset/theme acquisition |
| `Assets/Toolkit/Global/ValueObjects/RuntimeMissionPackageClone.cs` | `Create(template, isolateRound)`, `Supersede`, `IsolateRoundContents` used by the first layout edit |
| `Content/MicroGameConfigurationManager.cs` | Runtime package creation, configured serialization, recursive MIX swaps, and apply |
| `Overlay/UI/ConfigurationEditor.uss` | `.round-preview*` controls, scrolling, viewport and outline styling |
| `Overlay/UI/ConfigurationEditor.uxml` | Main editor shell; preview controls are built in C# |
| `Overlay/MicroGamesConfigurationOverlay.unity` | Five serialized gameplay preview camera references and fallback theme |
| `Assets/Toolkit/Localisation/Scripts/TextMeshPro/LocalizedTextMeshPro.cs` | `SetPreviewText` prevents normal localisation updates from replacing resolved preview text |
| `Assets/Toolkit/ManagerGeneratedContent/SpriteCache.cs` | Gameplay async image loading and `setNativeSize` contract |
| `Overlay/Tests/Editor/RoundPreview*Tests.cs`, `PresentationRegressionTests.cs` | Rendering, controller, identity, isolation, saved-output and shared-appearance regressions |
| `Overlay/Tests/PlayMode/PlayModeTests/RoundPreviewPlayModeTests.cs`, `Overlay/Tests/PlayMode/RoundPreviewSmoke.cs` | Runtime isolation/cleanup, synthetic fixtures and smoke player |
| `Overlay/Editor/RoundPreviewValidationRunner.cs`, `ConfigurationTestSuiteRunner.cs`, `ConfigurationPlayModeTestSuiteRunner.cs` | Focused and full test runners and development WebGL smoke build |

Mechanic value objects and actual gameplay presentation components live under `Mechanics/<Mechanic>/Scripts/ValueObjects` and `Scripts/ViewControllers`. Compare those consumers with the preview presenter when investigating parity. `Documentation/WYSIWYG-uitvoeringsplan.md` records implementation history and validation evidence; its ticket/branch history does not replace current source or a new test run.

## Controller and UI session

The Rounds tab adds **Edit round** (editable) or **Preview round** (read-only) when `missionSettingBase.SupportsRuntimePackageGeneration` and `RoundPreviewItems.Supports(round)` pass. `OpenRoundPreview` refuses while saving. It selects the current round by reference from `CollectRounds`, creates the panel, hides `editor-root`, applies organisation styling and starts loading. Opening does not generate or isolate an editable runtime package; that happens on the first accepted edit (see Editing session). `Original` context uses the same path read-only; deleted rounds are not excluded by this button gate.

`CollectRounds` recursively discovers MIX leaf owners with a visited set. It resolves ownership by round reference, then persistent ID only if necessary, and rejects ambiguous ownership. The root mission's runtime-generation capability still applies; a supported child does not bypass an unsupported MIX.

`LoadRoundPreviewAsync` increments `previewGeneration`, clears the old render, disposes the prior asset lease and captures the current panel. After asynchronous theme/sprite loads, it checks controller lifetime, generation and panel identity before installing the new preview. Closing, a later selection or controller destruction invalidates older completions; their leases still need cleanup. Preserve this ownership check rather than allowing a completed old task to replace the current image.

Theme resolution uses the injected `previewTheme`, then the payload's theme identifier through the lease, then `previewFallbackTheme`. `PreviewCamera` selects one of the five serialized camera prefabs. Missing camera, prefab, gameplay parent or theme resources must produce the existing load/unavailable state and leave the close/round controls usable.

The panel offers Round, Preview language (hidden with one language), Part, Pool sample, Object, Zoom and Fit image; an editable round adds Undo, Redo, Restore layout, Use custom positions (placement rounds) and, under advanced options, Copy layout from. Locate adds **Show answered state** and **Open panel**; Motion adds **Motion pose**. Changing presentation inputs disposes and rebuilds the render; selecting an object only updates the outline/details. Preview language and sample are local preview state: the language steers the render and the pool sample, never which language is edited. The initial sample is **Authored content** (`sample = -1`); language changes reset sample selection.

A short pointer gesture selects through `Pick`. In an editable round a left drag on a movable object moves it (committed on pointer-up); a left drag elsewhere, Shift-drag or middle-drag pans. Arrow keys pan, scroll or +/− zoom, F fits, Escape cancels a drag or closes, and Ctrl+Z / Ctrl+Shift+Z undo/redo outside text inputs. `CloseRoundPreview` invalidates pending loads, disposes the panel/render and asset lease, and restores the main editor. Keep those paths on content reload and `OnDestroy` too.

## Editing session and persistence

Nothing is cloned when the preview opens. The first accepted write calls `PrepareRoundLayout`: it clones the mission with `RuntimeMissionPackageClone.Create(MissionPackage, RoundLayoutMutation.Supports)`, so only supported rounds get their own objects, installs the clone, checks that the round list kept its shape, and supersedes the previous graph (or restores it on failure). Before that it retains the loaded assets and calls `ReleasePresentation`, because the old round objects are destroyed. `PrepareRoundLayoutEdit` rebinds the `RoundChoice` to the new round. Every write therefore validates twice: once on the current round, once on the isolated one.

Edits go through `TryChangeRoundLayout` (one object field), `TryChangeRoundLayoutFields` (several round fields as one action, e.g. bubble area or legend), `TryChangeRoundLayoutSlot`, `TryUseCustomRoundLayoutPositions`, `TryChangeRoundLayoutExclusion`, and `TryChangeRoundLayoutText`. Each captures a `LayoutState` before the write and calls `RecordRoundLayout`, which marks the editor dirty. The view wraps each call in `Edit`, which refreshes the preview with `RefreshRound`.

`GetRoundLayoutHistory` keys histories by round object and clears them when the runtime package changes. A `LayoutState` holds `RoundLayoutMutation.Snapshot` plus every translation of every text key in the round, so undo/redo restores text in all languages. Entries from one slider gesture merge (`roundLayoutGesture`); a new edit clears redo; history keeps at most 100 steps. `CanUndoRoundLayout` drops the history when the round no longer matches the expected state.

`CloseRoundPreview` disposes the view and the lease, shows the main editor, and rebuilds rounds and localisation. Closing the preview keeps the draft and its history; closing the whole editor discards both. Save remains `HandleSave` → `BuildMicroGameContentAsync` → `ICloudContent.Upload`: configuration from the runtime package, localisation from the controller DTO, pool CSV from the per-round, per-language cache. Validate a fresh deserialize/apply, not only the still-open instance.

## Rendering architecture and isolation

`PreviewMechanicAdapters.Create` is the sole round-type dispatch. Each adapter chooses the gameplay parent and source prefab or mechanic theme fallback, supplies a typed binding when extra mechanic context is needed, and calls `PreviewSceneBuilder.Add<T, TFactory>`. Bindings carry presentation inputs, not a reference back to the renderer.

`EditorObjectFactory<T>` requires an inactive parent, clones the chosen prefab with `Object.Instantiate`, adds the preview presenter and sets resolved preview text before activation. The presenter calls existing gameplay appearance methods while the gameplay components are still available. `PreviewIsolation.Strip` then removes those behaviours, and `ApplyVisibility` restores required preview visibility. Zenject resolves the typed presenter factory; it must not inject cloned gameplay components. Register a new presenter factory in `Installer.InstallPreviewBindings` if one is actually needed.

`RoundGameplayPreview` clones the selected camera under an inactive `HideAndDontSave` root. It creates a 1920 × 1080 RenderTexture and uses an unused layer from 8–30 to keep preview rendering isolated from scene objects. Missing unused layers is a construction error. It owns the camera, texture, object entries and render lifecycle, while adapters and presenters own mechanic-specific construction/presentation.

Rendering temporarily activates the stripped root, runs presenter `BeforeLayout`, forces canvas layout, runs `AfterLayout`, renders the camera and updates bounds, then deactivates the root in `finally`. Refresh recreates matching entries while preserving sibling order and rerenders. Construction/refresh failure disposes the partially built session. Keep resource registration before potentially failing construction.

Isolation strips non-presentation MonoBehaviours, audio, animations and particle systems, disables directors/navigation/colliders/physics, and disables graphic raycasts and CanvasGroup interaction. Never relax the inactive-build order: lifecycle or gameplay injection before stripping can change state or invoke services even if the final image looks correct.

Temporary instances, RenderTextures, created sprite wrappers and sample model copies are owned. Cached textures, authored prefabs/sprites and source value objects are borrowed. `PreviewResources` destroys only owned objects, using runtime or immediate destruction as appropriate. `RoundPreviewAssetLease` traverses lazy sprite references without calling mechanic `LoadAssetsAsync`, and balances its acquisitions and optional Addressables theme handle even when disposed during an in-flight load.

## Coordinates, bounds, identity and edit validation

- `RoundPreviewItems.ReferenceSize` is `(1920, 1080)`. Authored positions are centre-origin with Y up; `ToCanvas(x, y)` gives `(960 + x, 540 - y)`.
- `FitCanvas` fits the fixed image to the viewport, then applies zoom (0.25–4) and pan. Use `WorldToLocal` for pointer conversion through the scaled canvas; rendering remains at reference resolution.
- `CollectItems` reads authored arrays, recursively enters PuzzleChart `MicroRound` objects and deduplicates by `(source.Id, group)`. Visible items include round-level content plus the selected part. Preserve separate representations of shared IDs across stages.
- Placement slots use round source, `SlotField` and `SlotIndex`, with a temporary `GeneratedPosition`. They are not newly authored value objects and need no new GUIDs. `SameItem` also checks stage and slot identity.
- Picking projects actual graphic RectTransforms, sorts by canvas sorting layer/order/render order/depth, and respects masks and canvas clipping. Objects with an explicit interaction area or no visible graphics retain an appropriate fallback. Do not replace visible-artwork hits with the whole prefab root. Outline bounds and selectable graphics are related but serve different purposes.
- Sizes and pivots come from gameplay appearance and actual prefab RectTransforms. Preserve fractional sizes, integer model semantics and the mechanic's zero/native-size convention. Measured preview size is output, never a write to the source.
- Marked-as-deleted objects remain inspectable and are faded by the preview; selection never toggles them, only the inspector's Enabled switch does.
- `TryPrepare` allows only fields in `AllowedFields` that are `[SerializeField]` and not `[fsIgnore]`. `enabled` writes `IsMarkedAsDeleted` and exists only for plain images/texts outside a pool round; `CanEnable` checks motion and mole constraints. Disabled objects and stages accept no other writes.
- `TryValue` checks exact types, finite coordinates within ±100000, positive `Vector2` sizes, colours in `[0, 1]`, font sizes 1 to 1000, defined enums, and per-mechanic array rules. `Vector2Int` values are rounded before the size check.
- A `(0, 0)` size means native artwork size for `UsesNativeSize` objects (images and targets). The inspector only switches to or from it when both width and height are entered, and offers "Use native size".
- Every representation of an ID in the round receives a write; differing variants or values make the write ambiguous and it is refused. Drag deltas go through `TryGetPositionDelta`; `InsideImage` only limits dragging, the inspector accepts any valid position.

## Mechanic-specific presentation

| Mechanic | Current behavior and important boundaries |
| --- | --- |
| PuzzleChart | Round items plus the selected nested MicroRound; images, text, targets, draggables, capacity meters, selectors, information and skip buttons. Bind the correct owning round for target positioning and multiple-choice content. Respect type gates, theme sizes and `MoveToFront`. Information popups center after canvas layout. Ghost/placed gameplay states remain disabled in the sample. |
| LocateAndAnswer | Images/text/spots, authored or CSV samples, open option panels, answered markers and zoomed content. Prefer an authored spot prefab, then the round's `SpotPrefab`, then theme fallback. Hit size and native artwork size differ. Center eligible zoom panels in `EditorSpot.AfterLayout`, after `Canvas.ForceUpdateCanvases`. |
| PopTheBubbles | Images/text plus custom `overridePositions` or gameplay-helper-generated slots. Parent images by their authored layer. Use temporary sample content in slots; feedback rounds have no placement slots. |
| WhackTheMole | Images/text plus integer `overidePositions` (serialized spelling), or generated slots using theme mole dimensions. Exclude `takenPositions` while preserving original slot indices and authored image layers. Feedback rounds have no placement slots. |
| PuzzleMotion | Images/text/targets, obstacle bounds and agents at a fixed interpolated pose. `EditorAgent` uses seeded authored-agent ordering and shared `Round.ResolveSpawnPosition`, `GetStartPosition` and `GetDestination` helpers. Preserve least-used allocation for duplicate spawn rules without populating gameplay caches. `OverrideDestination == Vector2.zero` uses the rule destination. Apply orientation/upright parts after layout and top-layer canvas sorting before layout. This is a pose sample, not pathfinding or timed simulation. |

Generated placement positions are read-only. Missing/invalid theme dimensions produce no generated slots; previewing never materializes them into round arrays, only the explicit Use custom positions edit does. Empty content and explicit sample content must survive refresh without falling back to unrelated authored data.

`EditorSpot` copies a template into `PreviewResources` only when applying temporary sample positions/content. It retains option identity and limits visible options and correct-answer markers to available, nondeleted template slots. Options start neutral. Sample answered-position presence is explicit so `(0, 0)` remains meaningful; a missing override clears it on the temporary copy, not the authored source. An open panel renders above other spots. Complex pool eligibility fades ineligible examples; it does not change answers or template objects.

Common `EditorImage` and `EditorText` presenters reuse the mechanic's `ApplyAppearance`/`ApplyPreview`, type gates and prefab defaults. Inspect those shared methods for parity fixes rather than copying formatting calculations into the preview. Gameplay async image completion must respect `SpriteCache.SetImageAsync(..., setNativeSize)` so it does not overwrite authored fixed sizes. Text defaults, including margins, must reset from the prefab defaults rather than a previous sample.

Backgrounds use the current content cache or allowed authored round fallback and native sizing. They have no editable position/size fields in this implementation. Theme backgrounds are outside the current preview scope. When a cached background exists but is deleted, retain the controller's suppression of authored fallback so it does not reappear.

## Editable layout per mechanic

| Mechanic | Editable layout and constraints |
| --- | --- |
| PuzzleChart | Images and targets (position, size, colour), texts and ContentAndText draggables (position, size, alignment, font override, font size, colour), other draggables, capacity meters, information and skip buttons (bounds), selectors (position). Nested `MicroRound` stages are parts. |
| LocateAndAnswer | Images, texts, and spots. A spot has position, size and `overrideAnsweredPosition`; a `ZoomedImageWithText` spot adds panel text fields. Complex pool rounds (`ExpansionComplexLocateAndAnswer`) only allow spot size: positions stay in CSV. On an overview round each location (`MicroRound`) is a part, and its click area has position and size. "Show answered state" and "Open panel" only change the preview. |
| PopTheBubbles | Images/texts plus round fields `overridePositions`, `spawnAreaPosition`/`spawnAreaSize` (bubble area) and `legendPosition`/`legendSize`. Bubble area and legend are edited as one action each; the legend warns when bubbles can end up under it. |
| WhackTheMole | Images/texts plus `overidePositions` (serialized spelling) and `takenPositions` exclusions, both `Vector2Int[]`. "Exclude position" / "Allow position" refuse a change that leaves fewer free positions than `RequiredMolePositions`; `MolePositionLimits` feeds the count shown. |
| PuzzleMotion | Images, targets, obstacles, texts; agents have `spawnPosition` and `overrideDestination`; the round has `spawnPositions` rules, edited in the rule panel (`ChangeMotionRules`). Rules and agent sides are validated together (`ValidMotionLayout`). "Motion pose" only moves the preview. |

PopTheBubbles and WhackTheMole show generated slots read-only until **Use custom positions** copies them into the round array (`TryPrepareCustomPositions`); that needs theme dimensions and is one undo step. A slot is identified by field and index, never a GUID. `TryPrepareSlot` clones the array before replacing one entry. Feedback rounds have no slots.

## Localisation, pool samples and artwork

The controller supplies `localisationData`, the selected language, per-round/per-language `poolData`, `microGameContent` and `deletedAssetKeys`. Localisation tries the existing key, then the source-ID-prefixed key when needed. Preserve intentional empty translations; `SetPreviewText` freezes the resolved caption against normal locale callbacks. Do not change a source localisation key to display another caption.

`PreviewPoolSections` adapts the current CSV cache without importing it into a round. Flat pools become `DRAGGABLES`; sectioned pools keep their sections; placement formats map grouped content to `index:CONTENT`, `index:TEXTS` and `index:IMAGES`. `RoundPreviewPool` resolves headers, temporary replacements and sample choices. Flat/sectioned content, grouped placement rows and Locate questions are different formats.

PuzzleChart draggables and Motion agents receive a deterministic sample starting at the selected pool row. Auxiliary text/image/target rows resolve by authored names. Multiple-choice answers use translated authored keys or current pool Correct/Distractor/Target columns with the owning round's target order. Placement content cycles through slot samples without creating a persistent bubble/mole-to-slot assignment.

Simple Locate samples use `DRAGGABLES`; complex samples use `QUESTIONS` and `SPOTS`, including eligible spot IDs and optional answered coordinates. `LocateSpotSample` and `PlacementSample` are transient input, never serialized or applied to authored rounds. Pool selection must not call expansion `Apply`/`Import`, randomize runtime content, or rewrite cached CSV.

`RoundPreviewAssets.Resolve` filters by round ID, compatible MIX child and deletion key. It first accepts a unique exact full path; duplicate exact matches are ambiguous. Filename fallback prefers the selected language, then neutral assets, and succeeds only with one remaining match. Preserve current uploaded bytes and ambiguity handling. The controller applies similar identity/language rules to background fallback. Missing referenced images surface as unavailable preview content rather than silently substituting unrelated art.

## Text editing in every language

Text editing lives in the inspector's text block. `AddTextLanguages` shows one row per language in `languageField.choices`, each a badge (`loc-group__badge`) and a multiline delayed `TextField` named `layout-text-<language>`. Writable rows commit per language through `EditActions.ChangeText` → `TryChangeRoundLayoutText`, which writes `localisationData` and calls `SetLocalisation`. The key itself is never rewritten.

`RoundLayoutMutation.EditableTextField` names the field whose translation may change: `textKey` of plain texts and `descriptionKey` of Theme/ContentAndText draggables. `RoundLayoutTextKeys` scans the whole mission (rounds, MIX children, carousel content, expansions) once per round, package and localisation table, and keeps a key only when no other object or round consumes it. A draggable label never shares its key.

When a text is not writable, `RoundLayoutTextLock` gives the reason (round not editable, object disabled, pool text, functional text, no translation entry, shared key). Shared text and text of a disabled object still show every language read-only through `RoundLayoutReadOnlyText`; pool, functional and untranslated text show one disabled field. The reason also appears as a label (`layout-text-readonly`).

A commit rebuilds the inspector while the focus moves to the next language field. `FocusOutEvent` (trickle-down) stores that field's name in `pendingTextFocus` when the focus moves to another language row; `RebuildInspector` takes it and `RestoreTextFocus` schedules the focus back, unless the selection changed or the user focused something else. `ForgetTextFocus` clears it on loading and errors; a move to any other control, such as a colour slider, leaves no target.

The "Preview language" dropdown only chooses the language of the rendered preview and of the pool sample (`PreviewPoolSections` per language); it is hidden with one language and remembered across rebuilds.

## Copy and restore

`RoundLayoutCopySources` lists rounds (MIX included) for which `TryPrepareCopy` succeeds; the list refreshes lazily after edits. `TryPrepareCopy` requires the same supported type, feedback state, expansion type, unambiguous stages and objects, and matching array shapes. It matches persistent IDs first, then signatures of type, variant and fields, and captures all values before any write. `CopyChange.ApplyTo` refuses a destination that changed since the preflight and rolls back on failure.

Copy and restore write layout fields, placement/spawn arrays, bubble area and legend; they keep content, image paths, answers, enabled flags and IDs. Copying generated slots or mole exclusions needs matching modes; restore may change array lengths. **Restore layout** uses `RoundLayoutTemplate` (the unique template round with the same ID and type), asks through the confirmation modal, and records one undo step. Both still need Save.

## Validation entry points

Choose existing tests for the affected behavior rather than invoking a full build for a documentation-only change.

| Concern | Test class / examples |
| --- | --- |
| Controller/UI, no runtime-package creation or dirty state | `RoundPreviewIntegrationTests`: `OpenSelectLanguagePartAndClose_PreserveConfigurationAndDisposeRenderResources`, delayed-load invalidation, saving/load failure, empty pool text and small-viewport keyboard pan |
| MIX identity and asset resolution | `RoundPreviewIdentityTests`: child ownership, persistent IDs, no cache population, round/child/language/deletion lookup and ambiguity |
| PuzzleChart appearance and picking | `RoundPreviewPuzzleChartTests`: real prefabs/nested stages, type/theme sizing, target owner, `MoveToFront`, visible artwork hits, popups and lifecycle/injection isolation |
| Locate samples and panels | `RoundPreviewLocateTests`: centering after render/refresh, neutral options, marker/template limits, fractional sizes, independent sample positions and cleanup |
| Placement and Motion | `RoundPreviewPlacementMotionTests`: temporary/null/explicit samples, integer exclusions, image layers, native artwork, duplicate spawn allocation, navigation isolation and top-layer picking |
| Shared gameplay appearance | `PresentationRegressionTests`: delayed image loading/native sizing, cache reuse, prefab text defaults and preview text |
| Unchanged saved contract | `RoundPreviewSavedContentTests.PreviewControls_PreserveEverySavedFileAndReloadedRound` |
| Runtime rendering and repeated cleanup | `RoundPreviewPlayModeTests` and the synthetic `RoundPreviewSmoke` fixture |
| Isolation, edit guards, representations | `RoundLayoutMutationTests.cs` (`FirstEdit_ClonesCurrentValuesAndPersistentIds_WithoutTouchingTemplateOrSibling`, `InvalidOrUnlistedFields_LeavePackageBytesAndDirtyStateUntouched`, `NativeSizeAndVariants_RespectConcreteObjectContract`) |
| Edit session, save, discard | `RoundLayoutMutationTests.Session.cs` (`SessionPreviewClose_PreservesDraftAndHistory_WholeEditorCloseDiscardsBoth`, `SessionSaveSuccess_ThenFurtherEditsAndDiscard_RestoresUploadedSnapshot`) |
| Copy and restore | `RoundLayoutCopyTests.cs` (`CopyLayout_AmbiguousOrIncompatibleStructureRejectsBeforeAnyMutation`, `ResetLayout_RestoresMatchingTemplateLegacyBoundsAndKeepsContentVisibilityAndHistory`) |
| Text in every language | `RoundPreviewIntegrationTests.Text.cs` (`TextInspector_EditsEveryLanguage_UndoAndRedoGoBackOneLanguageAtATime`, `SharedText_ShowsEveryLanguageReadOnly_AndWritesNothing`, `DisabledObject_ShowsEveryLanguageReadOnly_AndWritesNothing`, `TypedText_CommitsOnLeaving_AndTheNextLanguageFieldKeepsTheFocus`, `OneLanguage_HidesThePreviewLanguage_AndShowsOneTextRow`) |
| Editing per mechanic and MIX | `RoundLayoutMutationTests.Locate.cs`, `.Overview.cs`, `.Pop.cs`, `.Mole.cs`, `.Motion.cs`, `.Mix.cs`; `RoundPreviewOverviewTests.cs`, `RoundLayoutContractTests.cs` |

The saved-content tests cover WM31, PUZ55, MIX47, POP14, PUM01 and LOA01. They use the real `BuildMicroGameContentAsync` route before/after preview controls, compare saved JSON, localisation, pool CSV, metadata and image bytes, then deserialize and verify round IDs and an existing session edit. Source models must also remain unchanged. This establishes preservation of the existing saved contract; it does not establish gameplay compatibility with every older player binary.

| Unity menu | Output |
| --- | --- |
| **Tools > MicroGames Configuration > Run Preview EditMode Tests** | `Library/TestResults/PreviewStep6.xml` |
| **Tools > MicroGames Configuration > Run Full Test Suite** | `Library/TestResults/ConfigurationOverlay.xml` |
| **Tools > MicroGames Configuration > Run PlayMode Visual Workflow > Run Preview Only** (or **Run All**) | `Library/TestResults/ConfigurationOverlay.PlayMode.xml` |
| **Tools > MicroGames Configuration > Build Read-only Preview Smoke Player** | Development WebGL build in an empty directory outside Assets; `smoke-build-result.txt` |

Preserve result files needed for review before another run overwrites them. EditMode render fixtures write images under `Temp/RoundPreviewValidation`; the broader PlayMode visual workflow writes screenshots under `Artifacts/MicroGamesConfigurationOverlay/UI-Test-Screenshots`. Inspect the actual completed results and rendered images, including small viewports, masks, selection, languages, part/sample changes and mechanic-specific controls. PlayMode screenshots need a rendering Game view; the workflow runner opens it.

The smoke builder requires the current WebGL target, creates a temporary synthetic scene using existing prefabs, avoids a new CCD content build and restores its settings/files in cleanup. Use it when runtime/player validation is relevant. Inspect its implementation before running because building changes temporary Unity project state.

For editing changes, verify edit → close/reopen → save/build → fresh apply with synthetic data, retaining templates and unrelated rounds. For rendering changes, check model/pool snapshots and borrowed assets before/after open, input changes, refresh, failed loading, switching rounds and close. Check repeated cycles for accumulation of cameras, RenderTextures, temporary sprites/model copies and retained Addressables references. Report actual runs and outstanding gameplay/player comparisons; historical test counts in the implementation plan are not fresh validation.
