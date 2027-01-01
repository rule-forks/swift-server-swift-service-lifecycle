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

public import Logging
public import UnixSignals

let deprecatedLoggerLabel = "service-lifecycle-deprecated-method-logger"

public struct ServiceGroupConfiguration: Sendable {
    public struct LoggingConfiguration: Sendable {
        public struct Keys: Sendable {
            public var signalKey = "sl-signal"
            public var gracefulShutdownSignalsKey = "sl-gracefulShutdownSignals"
            public var cancellationSignalsKey = "sl-cancellationSignals"
            public var serviceKey = "sl-service"
            public var servicesKey = "sl-services"
            public var errorKey = "sl-error"

            public init() {}
        }

        public var keys = Keys()

        public init() {}
    }

    public struct ServiceConfiguration: Sendable {

        public struct TerminationBehavior: Sendable, CustomStringConvertible {
            internal enum _TerminationBehavior {
                case cancelGroup
                case gracefullyShutdownGroup
                case ignore
            }

            internal let behavior: _TerminationBehavior

            public static let cancelGroup = Self(behavior: .cancelGroup)
            public static let gracefullyShutdownGroup = Self(behavior: .gracefullyShutdownGroup)
            public static let ignore = Self(behavior: .ignore)

            public var description: String {
                switch self.behavior {
                case .cancelGroup:
                    return "cancelGroup"

                case .gracefullyShutdownGroup:
                    return "gracefullyShutdownGroup"

                case .ignore:
                    return "ignore"
                }
            }
        }

        public var service: any Service
        public var successTerminationBehavior: TerminationBehavior
        public var failureTerminationBehavior: TerminationBehavior
        /// The name of this service in log metadata and error messages.
        public var serviceName: String

        public init(
            service: any Service,
            successTerminationBehavior: TerminationBehavior = .cancelGroup,
            failureTerminationBehavior: TerminationBehavior = .cancelGroup
        ) {
            self.service = service
            self.successTerminationBehavior = successTerminationBehavior
            self.failureTerminationBehavior = failureTerminationBehavior
            self.serviceName = "\(service)"
        }

        /// Makes a configuration whose service goes by `serviceName` in place of its description.
        public init(
            service: any Service,
            successTerminationBehavior: TerminationBehavior = .cancelGroup,
            failureTerminationBehavior: TerminationBehavior = .cancelGroup,
            serviceName: String
        ) {
            self.service = service
            self.successTerminationBehavior = successTerminationBehavior
            self.failureTerminationBehavior = failureTerminationBehavior
            self.serviceName = serviceName
        }
    }

    public var services: [ServiceConfiguration]

    public var gracefulShutdownSignals = [UnixSignal]()

    public var cancellationSignals = [UnixSignal]()

    public var logger: Logger

    public var logging = LoggingConfiguration()

    public var maximumGracefulShutdownDuration: Duration?

    public var maximumCancellationDuration: Duration?

    public init(
        services: [ServiceConfiguration],
        logger: Logger
    ) {
        self.services = services
        self.logger = logger
    }

    public init(
        services: [ServiceConfiguration],
        gracefulShutdownSignals: [UnixSignal] = [],
        cancellationSignals: [UnixSignal] = [],
        logger: Logger
    ) {
        self.services = services
        self.logger = logger
        self.gracefulShutdownSignals = gracefulShutdownSignals
        self.cancellationSignals = cancellationSignals
    }

    public init(
        services: [any Service],
        logger: Logger
    ) {
        self.services = Array(services.map { ServiceConfiguration(service: $0) })
        self.logger = logger
    }

    public init(
        services: [any Service],
        gracefulShutdownSignals: [UnixSignal] = [],
        cancellationSignals: [UnixSignal] = [],
        logger: Logger
    ) {
        self.services = Array(services.map { ServiceConfiguration(service: $0) })
        self.logger = logger
        self.gracefulShutdownSignals = gracefulShutdownSignals
        self.cancellationSignals = cancellationSignals
    }

    @available(*, deprecated)
    public init(gracefulShutdownSignals: [UnixSignal]) {
        self.services = []
        self.gracefulShutdownSignals = gracefulShutdownSignals
        self.logger = Logger(label: deprecatedLoggerLabel)
    }
}
