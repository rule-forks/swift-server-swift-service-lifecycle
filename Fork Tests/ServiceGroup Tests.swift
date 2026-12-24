import Async_Shutdown
import Logging
import ServiceLifecycle
import Testing

@Suite struct `ServiceGroup Tests` {
    struct Part: Service {
        let body: @Sendable () async throws -> Void
        func run() async throws { try await body() }
    }

    let logger = Logger(label: "group", factory: { _ in SwiftLogNoOpLogHandler() })

    @Test(.timeLimit(.minutes(1)))
    func `services added before a shutdown is triggered are started and finish in reverse order`() async throws {
        for _ in 0..<50 {
            let (events, event) = AsyncStream.makeStream(of: Int.self)
            let (starts, started) = AsyncStream.makeStream(of: Void.self)
            func part(_ number: Int) -> Part {
                Part {
                    started.yield()
                    try await gracefulShutdown()
                    event.yield(number)
                }
            }
            let group = ServiceGroup(services: [part(0)], logger: logger)
            async let running: Void = group.run()
            for await _ in starts { break }
            for number in 1...3 { await group.addServiceUnlessShutdown(part(number)) }
            await group.triggerGracefulShutdown()
            try await running
            event.finish()
            #expect(await events.reduce(into: []) { $0.append($1) } == [3, 2, 1, 0])
        }
    }

    @Test(.timeLimit(.minutes(1)))
    func `a shutdown reaches code that waits for a request of rule codes' async, and the other way round`() async throws {
        let (starts, started) = AsyncStream.makeStream(of: Void.self)
        let group = ServiceGroup(
            services: [
                Part {
                    started.yield()
                    try await Async.Shutdown.wait()
                    #expect(Task.isShuttingDownGracefully)
                }
            ],
            logger: logger
        )
        let shutdown = Async.Shutdown()
        try await shutdown.scope {
            #expect(!Task.isShuttingDownGracefully)
            async let running: Void = group.run()
            for await _ in starts { break }
            shutdown.request()
            try await running
            #expect(Task.isShuttingDownGracefully)
        }
    }

    @Test(.timeLimit(.minutes(1)))
    func `a group in a group is asked by the outer one and does not see a request made around it`() async throws {
        let (starts, started) = AsyncStream.makeStream(of: Void.self)
        let inner = ServiceGroup(
            services: [
                Part {
                    #expect(!Task.isShuttingDownGracefully)
                    started.yield()
                    try await gracefulShutdown()
                }
            ],
            logger: logger
        )
        let outer = ServiceGroup(services: [inner], logger: logger)
        async let running: Void = outer.run()
        for await _ in starts { break }
        await outer.triggerGracefulShutdown()
        try await running
    }

    @Test func `the error of a second run names the whole path of the caller's file`() async throws {
        let group = ServiceGroup(services: [], logger: logger)
        try await group.run()
        let error = await #expect(throws: ServiceGroupError.self) { try await group.run() }
        #expect(error?.errorCode == .alreadyFinished)
        #expect(error?.description.contains(#filePath) == true)
    }
}
