# Android development with Neovim as the editor

Date: 2026-11-07
Status: draft, awaiting approval

## Intent and why

Write all Android code — Kotlin, Gradle `.kts`, the occasional Java or XML file — in
Neovim, with completion, diagnostics and go-to-definition that know the *project's*
Gradle classpath: `androidx.*`, Compose, and the app's own classes. Everything that is
not typing stays in Android Studio: project creation, Gradle sync, live Compose
previews, emulator, run, debugger, Layout Inspector, Logcat.

There is no plugin that wires nvim into Android Studio, and the IDE exposes no
external-editor hook. The two programs simply share the project directory on disk:
Android Studio reloads files changed outside it, nvim re-reads files that Android
Studio creates, renames or rewrites. The real goal is therefore "one project, two
windows that never fight", plus Android-aware code intelligence in nvim.

## Goals

- Completion, quick fixes (including auto-import), diagnostics, go-to-definition
  (including into downloaded library sources), find-references, rename and format for
  Kotlin inside nvim, good enough that the IDE is never needed for code intelligence.
- Edits made in either program show up in the other without prompts or stale buffers.
- No change to how the app is built, run or previewed: that stays in Android Studio.
- Setup is per-machine, not per-project: switching projects requires no nvim edits.

## Non-goals

- Compose previews, emulator, run/debug, Logcat or Layout Inspector inside nvim.
- Replacing Android Studio's Gradle sync, resource handling or XML tooling.
- An Android Studio plugin, IDE scripting, or embedding nvim inside the IDE.
- Debugging from nvim. Kotlin LSP ships an experimental DAP; it is not used here.

## Anti-goals

- Two code indexes that disagree, so that nvim's diagnostics stop being trustworthy.
- Formatting churn: nvim and the IDE rewriting each other's files on save.
- A setup that needs a Gradle sync per edit, or that breaks while the IDE is open.

## Constraints (measured on this machine)

- Android Studio 2026.2.2 at `/opt/android-studio`, with JBR 25 at
  `/opt/android-studio/jbr`. The JDK on `PATH` is 27 (`/usr/bin/java`), which is newer
  than the Gradle/AGP toolchains in use expect — terminal Gradle must not use it.
- Android SDK at `~/Android/Sdk` (`platforms/android-37.0`), `adb` present.
  `ANDROID_HOME` is unset, `~/.gradle` does not exist, and there is no Android project
  on disk yet.
- nvim 0.12.6 on LazyVim; blink.cmp, conform.nvim, mason, and jdtls (Java) are already
  configured. `nvim-lspconfig` already ships the official `kotlin_lsp` preset, which
  launches `intellij-server --stdio`.
- 15 GB RAM, 12 cores, 409 GB free: room for a second ~2 GB index alongside the IDE's.
- Kotlin LSP is alpha software; its Android Gradle Plugin import is explicitly
  experimental.

## Approaches considered

### 1. JetBrains Kotlin LSP (`kotlin-lsp`) — chosen

The official LSP from JetBrains, built on IntelliJ's own Kotlin analysis and Gradle
import. This is the only option that produces completions from the real Gradle model,
so `androidx.compose.material3.*`, `Modifier`, `R.string.*` and project symbols all
resolve. It also brings IntelliJ inspections, "Add import" quick fixes, organize
imports, rename, formatting and call hierarchy.

Cost: alpha quality, a 368 MB download, ~2 GB RAM, its own Gradle import and index,
and Android support that can misbehave. It does not need Android Studio to run.

### 2. IdeaVim inside Android Studio

Vim keybindings in the IDE's own editor: full native intelligence, no second index, no
extra process, ten minutes to set up. Rejected because it is not nvim: no Lua config,
no LazyVim plugins (telescope, harpoon, oil, flash), partial Vim emulation, and it puts
the writing back inside the IDE — the opposite of the request. It stays as the
zero-risk fallback if the LSP proves unusable.

### 3. Community `kotlin-language-server` (fwcd)

Light (~100 MB) and stable, but its analysis is compiler-based with only partial Gradle
awareness. It finds plain Kotlin symbols but is weak on AGP/Compose specifics and knows
nothing about the Android model. Rejected: it technically runs, but the completion it
gives is the reason people stay in the IDE.

## The design

### Kotlin LSP

- Download the standalone Linux x64 archive, unpack under `~/.local/share/kotlin-lsp/`,
  and symlink `bin/intellij-server` into `~/.local/bin` (already on `PATH`).
- Enable through the existing `nvim-lspconfig` preset in a new
  `lua/plugins/kotlin.lua`, adding blink capabilities and
  `single_file_support = false`; `root_markers` come from the preset
  (`settings.gradle.kts`, `build.gradle.kts`, `pom.xml`, …).
- Project-local overrides come later only if a real project demands them.

### Editor side

- `ktfmt` from mason, wired into conform for `kotlin` with `--kotlinlang-style` so the
  result matches Android's four-space convention rather than Google's two-space style.
  nvim is the only formatter for Kotlin; the IDE's Actions on Save are turned off to
  match.
- Treesitter Kotlin parsing (LazyVim installs it on first Kotlin buffer).
- `autoread` plus a `FocusGained`/`BufEnter`/`CursorHold` `checktime` so a file touched
  by Android Studio is re-read instead of silently diverging.
- One keymap to hand the current file to the IDE (`studio <file>`, reusing the running
  instance) for previewing, debugging or inspecting without losing the cursor context.

### Environment

- `~/.gradle/gradle.properties`: `org.gradle.java.home=/opt/android-studio/jbr`,
  `org.gradle.jvmargs=-Xmx3g -XX:MaxMetaspaceSize=1g`, `org.gradle.parallel=true`,
  `org.gradle.caching=true`. `org.gradle.java.home` is what holds for terminal Gradle
  *and* for the Gradle Tooling API daemon the LSP's importer drives, so both land on the
  same supported JDK (JBR 25) as the IDE.
- `ANDROID_HOME=$HOME/Android/Sdk` in the shell profile so the LSP's Gradle import can
  locate `android.jar`; `JAVA_HOME` stays unset.
- The LSP is a Java process in its own right and needs JDK 25. The 368 MB Linux archive
  is sized like one with a bundled runtime; if `intellij-server` turns out to need an
  external JVM, point that process at `/opt/android-studio/jbr` in the plugin's `cmd`
  env rather than exporting a global `JAVA_HOME` that the shell's JDK 27 would shadow.
- Daemon sharing between the IDE and the LSP is an engineering goal, not a guarantee:
  it needs the same Gradle version and JVM. Plan for two daemons and lower
  `org.gradle.jvmargs` if the machine complains.

### Android Studio side

- Turn off *Settings → Appearance & Behavior → System Settings → Use "safe write"* so
  the IDE writes files in place and file watchers see the change.
- Turn off *Actions on Save → Reformat code / Optimize imports* for Kotlin, so the two
  formatters cannot rewrite each other's work. Autosave itself stays on.
- Nothing else. The IDE already reloads external changes and already runs the app.

### Same-file conflicts

The two programs edit the same bytes, so the rule is: nvim never clobbers, and never
silently loses work.

- A **clean** buffer is re-read when nvim regains focus, on `BufEnter`, and on idle —
  this is what makes IDE-side renames and rewrites visible.
- A **modified** buffer is left untouched; Neovim's own "changed on disk" warning is the
  signal, and the next save by the user wins. No auto-reload, no auto-discard.
- A file **renamed or deleted** by the IDE is not migrated in place. The stale buffer
  warns on save and the file is reopened from telescope or oil. Buffer-tracking file
  watchers are deliberately out of scope; the IDE is the place where renames happen and
  they are rare enough not to justify the machinery.

### First project and verification

Create one Compose "Empty Activity" project in Android Studio and let it finish sync
*and one build* before touching nvim, so `R`, `BuildConfig` and `build/generated`
already exist on disk; the LSP's own import is a second index over the same project,
not a replacement for that first build. Then open the same directory in nvim and
verify in order:

1. Completion inside a `@Composable` offers `androidx.compose.*` and project symbols.
2. `R.string.*` and `BuildConfig` resolve.
3. Go-to-definition on a Compose symbol opens the downloaded library source.
4. Typing an unresolved symbol offers the auto-import quick fix.
5. Save in nvim; the IDE's preview updates without a sync prompt or a reload question.
6. Rename in the IDE; the open nvim buffer either follows or reports "changed on disk",
   and reopening it shows the new name.
7. `:Format` is idempotent and produces four-space Kotlin; the IDE's Reformat Code is
   not used on Kotlin files.
8. Saving `build.gradle.kts` in nvim does not wedge either Gradle side.

Build-file and AGP versions may be adjusted if the alpha LSP's Android import rejects
the template's defaults — one step back at a time, with the version recorded — but a
project is never silently reconfigured, and if the import still fails the fallback path
applies rather than a cascade of downgrades.

## Risks and fallbacks

- **Alpha LSP fails to import the Android project.** Fall back to approach 3 for plain
  Kotlin and keep the IDE for anything Android-specific; or approach 2. Google's
  `android` CLI is *not* installed here, so "borrow the IDE's index" via
  `android studio find-usages` is only a later option if that separate download is
  added — it is not part of this design.
- **Memory pressure from two indexes.** Both Gradle imports may run their own daemon; if
  the machine struggles, lower `org.gradle.jvmargs` and exclude `build/` from nvim
  pickers.
- **Noisy or wrong Kotlin diagnostics.** Tune the server's inspection settings, or
  disable local inspections for the workspace, rather than learning to ignore squiggles.
- **JDK drift.** If AGP moves past JBR 25, revisit `org.gradle.java.home`; the IDE's
  bundled runtime is the reference.

## Left to the builder

- Exact server flags and settings names for the version actually installed (the
  project is alpha and its settings have been renamed before).
- Install location and update story for the LSP archive.
- Keymap choice, following LazyVim conventions.
- Whether `intellij-server` also serves Java files well enough to replace jdtls inside
  Android projects; test it, keep jdtls if not.
