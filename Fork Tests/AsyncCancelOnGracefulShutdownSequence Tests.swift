import ServiceLifecycle
import ServiceLifecycleTestKit
import Standard_Library_Extensions_Test_Support
import Testing

@Suite struct `AsyncCancelOnGracefulShutdownSequence Tests` {
    struct Late: AsyncSequence, AsyncIteratorProtocol, Sendable {
        let answers: AsyncStream<Int>
        let started: AsyncStream<Void>.Continuation
        func makeAsyncIterator() -> Self { self }
        mutating func next() async -> Int? {
            started.yield()
            return await Task.detached { [answers] in await answers.first { _ in true } }.value
        }
    }

    @Test(.hang, arguments: [true, false])
    func `a shutdown and a cancellation end the sequence while its base still waits`(_ isShutdown: Bool) async {
        let (answers, answer) = AsyncStream.makeStream(of: Int.self)
        let (starts, started) = AsyncStream.makeStream(of: Void.self)
        await testGracefulShutdown { trigger in
            let task = Task {
                var count = 0
                for await _ in Late(answers: answers, started: started).cancelOnGracefulShutdown() { count += 1 }
                return count
            }
            for await _ in starts { break }
            if isShutdown { trigger.triggerGracefulShutdown() } else { task.cancel() }
            #expect(await task.value == 0)
        }
        answer.yield(1)
    }
}
