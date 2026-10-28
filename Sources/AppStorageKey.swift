import SwiftUI
import Combine

struct AppStorageKey<Value> {
    fileprivate var name: String
    fileprivate(set) var defaultValue: Value
}

extension AppStorageKey: Sendable where Value: Sendable {}

extension AppStorage where Value == Bool {
    init(_ key: AppStorageKey<Bool>, store: UserDefaults? = nil) {
        self.init(wrappedValue: key.defaultValue, key.name, store: store)
    }
}

extension AppStorageKey<Bool> {
    static let roundProfilePictures = Self(
        name: "roundProfilePictures",
        defaultValue: false,
    )
}

extension UserDefaults {
    struct StringBasedKVOPublisher<Output>: Publisher {
        typealias Failure = Never

        var userDefaults: UserDefaults
        var key: AppStorageKey<Output>

        func receive<S: Subscriber>(subscriber: S)
            where S.Failure == Never, S.Input == Output
        {
            subscriber.receive(
                subscription: Observer(
                    userDefaults: userDefaults,
                    key: key,
                    downstream: subscriber
                )
            )
        }
    }

    private final class Observer<Downstream: Subscriber>: NSObject, Subscription {

        private var userDefaults: UserDefaults?
        private let key: AppStorageKey<Downstream.Input>

        private let lock: os_unfair_lock_t = .allocate(capacity: 1)
        private var demand = Subscribers.Demand.none

        private let downstreamLock = NSRecursiveLock()
        private let downstream: Downstream

        init(
            userDefaults: UserDefaults,
            key: AppStorageKey<Downstream.Input>,
            downstream: Downstream,
        ) {
            self.userDefaults = userDefaults
            self.key = key
            lock.initialize(to: .init())
            self.downstream = downstream
            super.init()
            userDefaults.addObserver(
                self,
                forKeyPath: key.name,
                options: [.new],
                context: nil,
            )
        }

        deinit {
            lock.deinitialize(count: 1)
            lock.deallocate()
        }

        override func observeValue(
            forKeyPath keyPath: String?,
            of object: Any?,
            change: [NSKeyValueChangeKey : Any]?,
            context: UnsafeMutableRawPointer?
        ) {
            os_unfair_lock_lock(lock)
            guard demand > 0,
                  keyPath == key.name,
                  object as AnyObject === userDefaults,
                  let newValue = change?[.newKey] as? Downstream.Input
            else {
                os_unfair_lock_unlock(lock)
                return
            }
            demand -= 1
            os_unfair_lock_unlock(lock)
            let newDemand = downstreamLock.withLock {
                downstream.receive(newValue)
            }
            os_unfair_lock_lock(lock)
            demand += newDemand
            os_unfair_lock_unlock(lock)
        }

        func request(_ demand: Subscribers.Demand) {
            os_unfair_lock_lock(lock)
            self.demand += demand
            os_unfair_lock_unlock(lock)
        }

        func cancel() {
            os_unfair_lock_lock(lock)
            guard let userDefaults else {
                os_unfair_lock_unlock(lock)
                return
            }
            self.userDefaults = nil
            os_unfair_lock_unlock(lock)
            userDefaults.removeObserver(self, forKeyPath: key.name)
        }
    }

    func publisher<Value>(
        for key: AppStorageKey<Value>
    ) -> StringBasedKVOPublisher<Value> {
        .init(userDefaults: self, key: key)
    }
}
