# Screens and features for screenshots (W09e.9, W10.1–W10.5)

The app is `GikhViewer.app` in Mode A and `״גיך־קוקער.app` in Mode B. It is always launched with a sample document (Q18): a
copy of `Samples/בײַשפּיל` outside the repository, opened at `מאָדעל/״ליסטע.gikh` (31 lines, three indentation levels, a
comment-only line). `DocumentGroup(viewing:)` with no document shows only the system open panel, which a check never
captures (QUESTIONS I6). `screens.tsv` holds the steps of each row.

| # | Screen or feature | How to reach it |
|---|---|---|
| 1 | Opened with a document (W10.1) | Launch with the sample document. The window shows the file tree of the document's folder in the sidebar and the document in one pane |
| 2 | RTL rendering (W10.2) | The same window. Lines are right-aligned, indentation grows from the right, no marker is visible, the window is mirrored (D-0089) |
| 3 | Syntax highlighting (W10.3) | Click `״זאַך.gikh` in the sidebar: keywords, type names with ״, names, the string with `/(…)` interpolations, comments and numbers each in their own colour |
| 4 | File-tree sidebar (W10.4) | The sidebar lists the files of the folder the viewer was launched on (`מאָדעל`: `״זאַך.gikh`, `״ליסטע.gikh`). Click `״זאַך.gikh` and then `״ליסטע.gikh`: each replaces the focused pane. The project-root tree, with folders that expand (`בליק`, `מאָדעל`) and `״הױפּט־בליק.gikh`, is the screen of W10.4, which launches on the project's top-level file |
| 5 | Tiling (W10.5) | "צולײגן אַ שויב" (Add Pane) in the toolbar, click `״ליסטע.gikh`: two files side by side. Again "צולײגן אַ שויב" and `״זאַך.gikh` for three, and once more with `״ליסטע.gikh` for four, the most (the viewer must stay open: task 0233) |

## Known limits (D-0180; the same in the English original)

- Folders in the sidebar expand only by a click on their triangle, not from the keyboard (Right or Left arrow).
- In a window about 900 pt wide the sidebar column covers part of the pane beside it.
- The sidebar toggle's accessibility label is the system's English "Hide Sidebar".
