# 0129: the labels of `(offset:element:)`: wontfix

`repro.swift`: "cannot convert value of type '(offset: Int, element: String)' to specified type '(פֿאַררוקונג: Int, …)'".
Attempts: `.פֿאַררוקונג` on the element: "has no member". A wrapper `ענומערירט()` returning an array of relabelled tuples
compiles and loops the same, but it is a new function with another result type (`EnumeratedSequence<[String]>` does not
accept it), a reimplementation as in task 0095, not a rename.
