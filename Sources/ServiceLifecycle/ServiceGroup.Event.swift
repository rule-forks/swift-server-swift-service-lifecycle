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

internal import UnixSignals

extension ServiceGroup {
    enum Event: Sendable {
        case finished(index: Int)
        case threw(index: Int, error: any Swift.Error)
        case signal(UnixSignal)
        case request(Request)
        case inheritedShutdown
        case timeout
        case cancellation
        case ended
    }
}
