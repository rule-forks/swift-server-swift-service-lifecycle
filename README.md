# swift-server-swift-service-lifecycle

A fork of [swift-server/swift-service-lifecycle](https://github.com/swift-server/swift-service-lifecycle) 2.13.0: its API over rule.codes' packages. Not affiliated with swift-server.

The original is the work of swift-server, under the Apache 2.0 licence, and is available at the link above. Its code in this fork keeps that licence and its notice (`LICENSE-APACHE` and `NOTICE`). rule.codes' own code is under the AGPL 3.0 only, so the package as a whole is under the AGPL 3.0 (`LICENSE`), or under the [commercial licence](https://rule.codes/licence), which is not on sale yet.

The API of [swift-service-lifecycle](https://github.com/swift-server/swift-service-lifecycle) 2.13.0, over rule.codes' [async](https://github.com/rule-codes/async), [kernel](https://github.com/rule-codes/kernel) and [lock](https://github.com/rule-codes/lock).

Code that is written against the original builds against this one when its manifest changes the lines below. The modules are still `ServiceLifecycle`, `ServiceLifecycleTestKit` and `UnixSignals`, and the original's own tests pass against it, unchanged, save two that read its internal Dispatch sources (see below).

| The original's name | What gives it here |
|---|---|
| `gracefulShutdown`, `withGracefulShutdownHandler`, `withTaskCancellationOrGracefulShutdownHandler`, `cancelWhenGracefulShutdown`, `Task.isShuttingDownGracefully`, `testGracefulShutdown` | `Async.Shutdown` of rule.codes' async: a request to finish that a task and its child tasks see. Code that asks `Async.Shutdown` sees the shutdown of a `ServiceGroup`, and the other way round |
| `cancelOnGracefulShutdown()` on an asynchronous sequence | `Async.Shutdown.Sequence` of rule.codes' async |
| `UnixSignalsSequence` | `Kernel.Signal.Stream` of rule.codes' kernel. The original uses Dispatch. As there, a signal that was trapped once does not end the process later, and signals that come while nobody reads wait for the reader |
| `UnixSignal` | The original's thirteen names, with the numbers of `Kernel.Signal.Number` |
| `ServiceGroup`, `ServiceGroupConfiguration`, `ServiceGroupError`, `Service`, `ClosureService` | The original's code. `Service.Group` of rule.codes' [service](https://github.com/rule-codes/service) also finishes services in reverse order, but it has other rules: it reports a service that is late as an error, goes on when another service ends during a shutdown, and writes no log |
| `Logger` in the configuration of a group | The fork [swift-log](https://github.com/rule-forks/swift-log) |
| swift-async-algorithms, which the original uses inside | not used |

```swift
// The original
.package(url: "https://github.com/swift-server/swift-service-lifecycle", from: "2.13.0")
.product(name: "ServiceLifecycle", package: "swift-service-lifecycle")

// This fork
.package(url: "https://github.com/rule-forks/swift-server-swift-service-lifecycle", branch: "main")
.product(name: "ServiceLifecycle", package: "swift-server-swift-service-lifecycle")
```

A manifest that also names swift-log names its fork instead, because a `Logger` goes into the group:

```swift
.package(url: "https://github.com/rule-forks/swift-log", branch: "main")
.product(name: "Logging", package: "swift-log")
```

On Apple platforms the manifest also declares at least version 27 for each platform it builds for, because this package does:

```swift
platforms: [.macOS("27.0"), .iOS("27.0")]
```

SwiftPM names a package by the last part of its URL, so the `package:` name of the lifecycle products changes, and that of swift-log stays. Where another dependency still takes one of the two originals, the root package names both forks and also sets mirrors, and SwiftPM fetches the forks in their place. SwiftPM reads an address with `.git` at its end as another one, so there is a line for each form:

```sh
swift package config set-mirror --original https://github.com/swift-server/swift-service-lifecycle --mirror https://github.com/rule-forks/swift-server-swift-service-lifecycle
swift package config set-mirror --original https://github.com/swift-server/swift-service-lifecycle.git --mirror https://github.com/rule-forks/swift-server-swift-service-lifecycle
swift package config set-mirror --original https://github.com/apple/swift-log --mirror https://github.com/rule-forks/swift-log
swift package config set-mirror --original https://github.com/apple/swift-log.git --mirror https://github.com/rule-forks/swift-log
```

A dependency that names a version of an original then takes the fork's `main` as well, because the root package names that branch. A scratch package on Linux with Swift 6.4.4 that also takes Hummingbird 2 proved these lines on 25 December 2026: with the mirrors its server builds, answers a request and finishes in order at SIGTERM. Without them SwiftPM gave no answer: it was still planning the build when it was stopped, so set them.

On Apple platforms a mirror helps only where the package that takes the original declares version 27 too: SwiftPM refuses a package that depends on one with a higher minimum version than its own. Most libraries declare a lower one, and such a library needs a fork of its own before it can stand beside this one there. Linux has no such limit.

Name the branch `main`: there are no version tags until rule.codes' packages have theirs. It builds with Swift 6.4 for Linux and for macOS, iOS, tvOS, watchOS and visionOS 27. The code for Windows is not checked here. There are no traits.

The fork's own tests are in `Fork Tests`: the order of services that are added while the group runs, a group inside a group, a shutdown that crosses into rule.codes' async, a sequence whose base does not answer, and the signals the original's tests leave out.

No rule.codes package depends on this one.

## What differs from swift-service-lifecycle

- missing `ConcurrencyHelpers.*`: a target inside the original's package that no product offers: a lock and a box with a lock. rule.codes' lock takes its place.
- compile `Tests/UnixSignalsTests/UnixSignalTests.swift`: its tests `testDispatchSourcesAreCancelledWhenSequenceIsReleased` and `testDispatchSourcesAreReleasedWhenInitIsCancelled` read the original's internal Dispatch sources, which this fork does not have, so the fork's copy leaves the two out. The check sets the original's whole file aside; its other tests run from the fork's copy.

## Notice

The names, tests, documentation and the code marked above as the original's are Apple's and the SwiftServiceLifecycle project authors', under the Apache 2.0 licence in `LICENSE-APACHE`, with their notice in `NOTICE`. Each file that comes from the upstream keeps its header, and a changed one says so.

## License

- rule.codes' own code: the AGPL 3.0 only (`LICENSE`), or the [commercial licence](https://rule.codes/licence), which is not on sale yet.
- The original's code: the Apache 2.0 licence (`LICENSE-APACHE` and `NOTICE`).
