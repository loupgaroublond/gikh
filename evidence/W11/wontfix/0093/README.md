# 0093: override, `required init`: wontfix

`repro.swift`: "method does not override any method from its superclass". Attempts: `@objc(loadView) override func` with a
Yiddish Swift name: the same error; without `override`: "method … with Objective-C selector 'loadView' conflicts with
method 'loadView()' from superclass". An override is matched by Swift name and signature; `@_implements` applies only
to protocol requirements.
