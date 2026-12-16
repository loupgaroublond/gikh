# 0094: enum case patterns: wontfix

`repro.swift`: "switch must be exhaustive" (forwarded `static var` cases are expression patterns, matched through `~=`;
the compiler cannot see they cover the enum) and "'let' binding pattern cannot appear in an expression" (a `static func`
payload case cannot bind). Attempts: a custom `~=` operator for the function case ("'_' can only appear in a pattern");
an optional property used as a pattern ("member … produces result of type 'Int?', but context expects 'Side'"). No
declaration adds a case to an enum from outside, and an extension cannot.
