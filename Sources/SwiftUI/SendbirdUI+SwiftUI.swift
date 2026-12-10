//
//  SendbirdUI+SwiftUI.swift
//  SendbirdUIKit
//
//  Created by Kai Lee on 7/5/24.
//

import SwiftUI
import SendbirdChatSDK

extension SendbirdUI {
    static func findChannelListViewControllerFromSwiftUI(
        rootViewController: UIViewController?,
        channelType: ChannelType
    ) -> UIViewController? {
        guard let rootHostingViewController = rootViewController else {
            return nil
        }
        
        var stack: [UIViewController] = [rootHostingViewController]
        while !stack.isEmpty {
            let currentViewController = stack.removeFirst()
            
            // The channel list will be found before the channel
            // because the search is performed breadth-first
            if matchChannelListViewController(currentViewController, channelType: channelType)
                || matchChannelViewController(currentViewController, channelType: channelType) {
                return currentViewController
            }
            
            stack.append(contentsOf: currentViewController.children)
        }
        
        return nil
    }
}

// MARK: - Push notification
import Combine
extension SendbirdUI {
    public class PushPayloadManager: ObservableObject {
        /// All published event should be received on main thread
        /// to prevent data race
        static let shared = PushPayloadManager()
        
        @Published private(set) var payload: [AnyHashable: Any] = [:]
        @Published private(set) var channel: [AnyHashable: Any] = [:]
        @Published private(set) var channelURL: String?

        private static let pendingPushUpdatesLock = NSLock()
        private static var pendingPushUpdates: [() -> Void] = []
        // main에서만 접근한다. 발행 중 요청한 작업은 현재 작업이 끝난 뒤에 처리한다.
        private static var isApplyingPushUpdates = false
        
        /// Saves the Sendbird payload of a push notification and publishes its channel URL through ``pushNotificationPublisher``.
        ///
        /// The published values are updated on the main thread in the order the saves were made.
        /// When called off the main thread, this method returns before the values are updated,
        /// so a subscriber added right after the call can still receive the previous channel URL first.
        /// - Parameter userInfo: The `userInfo` of the received push notification.
        public static func save(userInfo: [AnyHashable: Any]) {
            if
                let sendbirdPayload = userInfo["sendbird"] as? [AnyHashable: Any],
                let channel = sendbirdPayload["channel"] as? [AnyHashable: Any] {
                enqueuePushUpdate {
                    shared.payload = sendbirdPayload
                    shared.channel = channel
                    shared.channelURL = channel["channel_url"] as? String
                }
            } else {
                Log.error("Sendbird payload not found")
            }
        }
        
        public static var pushNotificationPublisher: AnyPublisher<String, Never> {
            shared.$channelURL
                .compactMap { $0 }
                .eraseToAnyPublisher()
        }
        
        func clear() {
            Self.enqueuePushUpdate { [weak self] in
                guard let self = self else { return }
                self.clearStoredPayload()
            }
        }

        // 이동할 URL을 읽고 지우는 동안 다른 푸시를 반영하지 않는다.
        func consumeChannelURL(_ onChannelURL: @escaping (String) -> Void) {
            Self.enqueuePushUpdate { [weak self] in
                guard let self = self, let channelURL = self.channelURL else { return }
                self.clearStoredPayload()
                onChannelURL(channelURL)
            }
        }

        private func clearStoredPayload() {
            self.payload = [:]
            self.channel = [:]
            self.channelURL = nil
        }

        // main 호출도 같은 목록에 넣어 먼저 접수된 저장과 삭제부터 적용한다.
        private static func enqueuePushUpdate(_ update: @escaping () -> Void) {
            pendingPushUpdatesLock.lock()
            pendingPushUpdates.append(update)
            pendingPushUpdatesLock.unlock()

            Thread.executeOnMain(applyPendingPushUpdates)
        }

        // 대기 목록을 한 번에 꺼내 접수 순서대로 반영한다. main 호출은 develop처럼 돌아오기 전에 반영된다.
        // 반영 중(발행, 채널 이동)에 들어온 요청은 같은 호출에서 이어 돌지 않고 다음 main 차례에 반영한다.
        // 그래서 발행마다 다시 저장하는 구독자가 있어도 main을 계속 잡지 않는다.
        private static func applyPendingPushUpdates() {
            guard !isApplyingPushUpdates else {
                DispatchQueue.main.async(execute: applyPendingPushUpdates)
                return
            }
            isApplyingPushUpdates = true
            defer { isApplyingPushUpdates = false }

            pendingPushUpdatesLock.lock()
            let updates = pendingPushUpdates
            pendingPushUpdates = []
            pendingPushUpdatesLock.unlock()

            updates.forEach { $0() }
        }
    }
}
