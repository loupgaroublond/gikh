# 0095: variadics (`print`): wontfix

`repro.swift`: "cannot pass value pack expansion to non-pack parameter of type 'Any'" (a parameter pack cannot be
forwarded to a variadic). Attempts: `let דרוקן = print` ("missing arguments": the value has no variadic and no
defaults); `Any...` forwarded as an array compiles but prints `[1, 2]` for `דרוקן(1, 2)` where `print(1, 2)` prints
`1 2` (`run.txt`: not a rename); spreading `items...`: "cannot convert value of type 'Any...'". A function that joins
`String(describing:)` and prints once would print the same, but it is a reimplementation, not a rename (D-0172 item 4,
QUESTIONS K1).
