// ===----------------------------------------------------------------------===//
//
// This source file is part of the SwiftServiceLifecycle open source project
//
// Copyright (c) 2023 Apple Inc. and the SwiftServiceLifecycle project authors
// Licensed under Apache License v2.0
//
// See LICENSE.txt for license information
// See CONTRIBUTORS.txt for the list of SwiftServiceLifecycle project authors
//
// SPDX-License-Identifier: Apache-2.0
//
// ===----------------------------------------------------------------------===//

// Changed by rule-forks from the original. The changes are in the history of this repository.

internal import Kernel
internal import Kernel_Signal
internal import Lock

extension UnixSignalsSequence {
    final class Storage: Sendable {
        let stream: AsyncStream<UnixSignal>

        private let relay: Task<Void, Never>?

        // SAFETY: an iterator is made in a synchronous call on any thread, so an actor cannot hold this.
        private let isIterated = Lock(false)

        init(signals: Set<UnixSignal>) {
            let (stream, continuation) = AsyncStream.makeStream(of: UnixSignal.self)
            self.stream = stream
            #if os(Windows)
                relay = nil
            #else
                Self.trap(signals)
                guard !signals.isEmpty, !Task.isCancelled else {
                    continuation.finish()
                    relay = nil
                    return
                }
                let caught = Self.caught(signals)
                let named = Dictionary(uniqueKeysWithValues: signals.map { ($0.wrapped.number, $0) })
                relay = Task {
                    for await number in caught {
                        if let signal = named[number] { continuation.yield(signal) }
                    }
                    continuation.finish()
                }
            #endif
        }

        deinit { relay?.cancel() }
    }
}

extension UnixSignalsSequence.Storage {
    func begin() {
        isIterated.withLock { isIterated in
            precondition(!isIterated, "UnixSignals only allows a single iterator to be created")
            isIterated = true
        }
    }
}

#if !os(Windows)
    extension UnixSignalsSequence.Storage {
        // SAFETY: a sequence can be made on any thread, and a signal once trapped stays trapped for the whole process.
        private static let trapped = Lock<[UnixSignal: Kernel.Signal.Stream]>([:])

        private static func trap(_ signals: Set<UnixSignal>) {
            trapped.withLock { trapped in
                for signal in signals where trapped[signal] == nil { trapped[signal] = caught([signal]) }
            }
        }

        private static func caught(_ signals: Set<UnixSignal>) -> Kernel.Signal.Stream {
            do throws(Kernel.Signal.Stream.Error) {
                return try Kernel.Signal.Stream(signals.map(\.wrapped.number))
            } catch {
                preconditionFailure("The signals \(signals) cannot be trapped: \(error)")
            }
        }
    }
#endif
