# Screens to capture later (W10.1–W10.5)

The app was not launched while writing it. Build first (in `.mode-a/viewer/`):

```
xcodegen generate && xcodebuild -scheme GikhViewer -configuration Debug -derivedDataPath .build/dd build
```

`APP=.build/dd/Build/Products/Debug/GikhViewer.app` and `S=Samples/בײַשפּיל` below.

| # | Screen | How to reach it |
|---|---|---|
| W10.1a | Open dialog | Launch the app with no file: `open "$APP"`. `DocumentGroup` shows the open panel (or use File > Open…). Choose `$S/״ליסטע־אַפּ.gikh`. Screenshot the panel, then the window. |
| W10.1b | Opened with `open -a` | `open -a "$PWD/$APP" "$PWD/$S/״ליסטע־אַפּ.gikh"`. Screenshot the window that opens. |
| W10.2 | RTL rendering | Same window, or `open -a "$PWD/$APP" "$PWD/$S/מאָדעל/״ליסטע.gikh"` (31 lines, three indentation levels, a comment-only line). Lines are right-aligned, indentation grows from the right, no marker is visible. `״ליסטע־אַפּ.gikh` line 1 shows the one left-to-right run (`SwiftUI` inside LRI…PDI). |
| W10.3 | Highlighting | `open -a "$PWD/$APP" "$PWD/$S/מאָדעל/״זאַך.gikh"`: keywords (pink, bold), type names with ״ (purple), names (teal), the string with `/(…)` interpolations (red), the `///` and trailing `//` comments (green), numbers (orange). |
| W10.4 | File-tree sidebar | Any window opened from `$S/״ליסטע־אַפּ.gikh` shows `בליק` and `מאָדעל` with their files in the sidebar. Expand both folders, click `״הויפּט־בליק.gikh`: it replaces the focused pane. Also "Open Folder" (toolbar) → choose `$S`. |
| W10.5 | Tiling | In that window click "Add Pane" (toolbar), then click `מאָדעל/״ליסטע.gikh` in the sidebar: two files side by side. Click "Add Pane" again and choose `מאָדעל/״זאַך.gikh` for three. Clicking a pane's header focuses it; the x closes it. |
