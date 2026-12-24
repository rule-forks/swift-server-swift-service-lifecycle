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

public struct UnixSignal: Hashable, Sendable, CustomStringConvertible {
    internal enum Wrapped {
        case sigabrt
        case sighup
        case sigill
        case sigint
        case sigsegv
        case sigterm
        case sigusr1
        case sigusr2
        case sigalrm
        case sigquit
        case sigwinch
        case sigcont
        case sigpipe
    }

    let wrapped: Wrapped
    private init(_ wrapped: Wrapped) {
        self.wrapped = wrapped
    }

    public var rawValue: Int32 {
        #if os(Windows)
            -1
        #else
            Int32(wrapped.number)
        #endif
    }

    public var description: String {
        return String(describing: self.wrapped)
    }

    public static let sigabrt = Self(.sigabrt)
    public static let sighup = Self(.sighup)
    public static let sigill = Self(.sigill)
    public static let sigint = Self(.sigint)
    public static let sigquit = Self(.sigquit)
    public static let sigsegv = Self(.sigsegv)
    public static let sigterm = Self(.sigterm)
    public static let sigusr1 = Self(.sigusr1)
    public static let sigusr2 = Self(.sigusr2)
    public static let sigalrm = Self(.sigalrm)
    public static let sigwinch = Self(.sigwinch)
    public static let sigcont = Self(.sigcont)
    public static let sigpipe = Self(.sigpipe)
}

extension UnixSignal.Wrapped: Hashable {}
extension UnixSignal.Wrapped: Sendable {}

extension UnixSignal.Wrapped: CustomStringConvertible {
    var description: String {
        switch self {
        case .sigabrt:
            return "SIGABRT"

        case .sighup:
            return "SIGHUP"

        case .sigill:
            return "SIGILL"

        case .sigint:
            return "SIGINT"

        case .sigquit:
            return "SIGQUIT"

        case .sigsegv:
            return "SIGSEGV"

        case .sigterm:
            return "SIGTERM"

        case .sigusr1:
            return "SIGUSR1"

        case .sigusr2:
            return "SIGUSR2"

        case .sigalrm:
            return "SIGALRM"

        case .sigwinch:
            return "SIGWINCH"

        case .sigcont:
            return "SIGCONT"

        case .sigpipe:
            return "SIGPIPE"
        }
    }
}

#if !os(Windows)
    extension Int32 {
        init(_ signal: Kernel.Signal.Number) {
            self = signal.rawValue
        }
    }

    extension UnixSignal.Wrapped {
        var number: Kernel.Signal.Number {
            switch self {
            case .sigabrt: .abort

            case .sighup: .hangup

            case .sigill: .illegal

            case .sigint: .interrupt

            case .sigquit: .quit

            case .sigsegv: .segmentation

            case .sigterm: .terminate

            case .sigusr1: .user1

            case .sigusr2: .user2

            case .sigalrm: .alarm

            case .sigwinch: .windowChange

            case .sigcont: .continue

            case .sigpipe: .pipe
            }
        }
    }
#endif
