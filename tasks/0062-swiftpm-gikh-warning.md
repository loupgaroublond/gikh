+++
id = "0062"
title = "SwiftPM packages: the 'no rule to process file .gikh' warning cannot be removed"
status = "wontfix"
waypoint = "W04"
kind = "bug"
priority = 3
owner = "spike-0018 (opus)"
depends_on = []
created = 2026-11-28T22:26:44Z
updated = 2026-11-28T22:26:44Z
evidence = ["evidence/W04/0018-warning-investigation.md"]
closed_reason = "Not fixable with Swift 6.4 without a committed placeholder .swift file, which breaks the only-source-is-.gikh rule; recorded in D-0031; the user may choose the placeholder (QUESTIONS.md B13)"
+++

The SwiftPM half of task 0018. The investigation tried eleven layouts and read the SwiftPM and
swift-build sources: a declared `.gikh` source always gets the warning; an undeclared one makes
SwiftPM drop the target before plugins run. Check W04.4 allows exactly this warning and fails on
any other.
