import XCTest
@testable import SurveyController

private final class TestCredentials: RandomIPCredentials, @unchecked Sendable {
    private var values: [String: String] = [:]
    private let queue = DispatchQueue(label: "test.random-ip.credentials")
    var rejectWritesWithPrefix: String?
    var discardWrites = false

    func read(_ account: String) -> String? {
        queue.sync { values[account] }
    }

    func write(_ token: String, for account: String) throws {
        if let prefix = rejectWritesWithPrefix, account.hasPrefix(prefix) {
            throw RandomIPAuthError.credentialStorage
        }
        if !discardWrites {
            queue.sync { values[account] = token }
        }
    }

    func remove(_ account: String) {
        queue.sync { values[account] = nil }
    }
}

private func reply(_ payload: [String: Any], status: Int = 200) throws -> HTTPResponse {
    let data = try JSONSerialization.data(withJSONObject: payload)
    return HTTPResponse(statusCode: status, body: data, text: "")
}

private func activationReply(_ token: String, redeemed: Bool) throws -> HTTPResponse {
    try reply([
        "user_id": 73, "token_type": "Bearer", "access_token": token,
        "remaining_quota": 12.5, "total_quota": 20, "redeemed": redeemed
    ])
}

final class RedemptionTests: XCTestCase {
    private let suite = "test.redemption." + UUID().uuidString
    private let credentials = TestCredentials()
    private let card = String(repeating: "a", count: 16)

    private func reopen() -> RandomIPSessionStore {
        RandomIPSessionStore(defaults: UserDefaults(suiteName: suite)!, credentials: credentials)
    }

    override func tearDown() {
        UserDefaults(suiteName: suite)?.removePersistentDomain(forName: suite)
        super.tearDown()
    }

    @MainActor
    func testLostResponseAndRestartRestoreAccountWithoutAnotherCredit() async throws {
        let firstStore = reopen()
        let device = firstStore.deviceId
        let key = "activation:\(device)"
        let first = BackendClient(store: firstStore) { [credentials] url, body, headers in
            XCTAssertEqual(url, cardRedeemEndpoint)
            XCTAssertEqual(headers["X-Device-ID"], device)
            XCTAssertNil(headers["Authorization"])
            let token = try XCTUnwrap(body["activation_token"] as? String)
            XCTAssertEqual(token.count, 64)
            XCTAssertTrue(credentials.read(key) == token)
            throw TransportError.network("响应中断")
        }
        let firstModel = AppModel(backend: first)
        firstModel.redeemCardCode = card
        await firstModel.redeemCard()
        XCTAssertEqual(firstModel.redeemCardCode, card)
        XCTAssertFalse(firstStore.readSession().isReady)
        let pending = try XCTUnwrap(credentials.read(key))
        let retry = BackendClient(store: reopen()) { _, body, headers in
            XCTAssertEqual(headers["X-Device-ID"], device)
            XCTAssertTrue(body["activation_token"] as? String == pending)
            return try activationReply(pending, redeemed: false)
        }
        let model = AppModel(backend: retry)
        model.redeemCardCode = card
        await model.redeemCard()
        XCTAssertTrue(model.toastMessage.contains("已恢复"))
        XCTAssertTrue(model.redeemCardCode.isEmpty)
        XCTAssertTrue(model.quotaKnown)
        XCTAssertEqual(model.quotaRemaining, 12.5)
        XCTAssertEqual(model.quotaTotal, 20)
        XCTAssertNil(credentials.read(key))
        let restored = try reopen().checkedSession()
        XCTAssertTrue(restored.isReady)
        XCTAssertTrue(restored.token == pending)
        let data = try XCTUnwrap(UserDefaults(suiteName: suite)?.data(forKey: "surveycontroller.randomip.session"))
        XCTAssertNil(data.range(of: Data(pending.utf8)))
        XCTAssertNil(data.range(of: Data(card.utf8)))
    }

    func testActivationRequiresVerifiedStorageBeforeSendingCard() async throws {
        let client = BackendClient(store: reopen()) { _, _, _ in
            XCTFail("凭据写入失败时不应发送卡密")
            throw RandomIPAuthError.invalidResponse
        }
        for discard in [true, false] {
            credentials.discardWrites = discard
            credentials.rejectWritesWithPrefix = discard ? nil : "activation:"
            do {
                _ = try await client.redeemCard(cardCode: card)
                XCTFail("应报告凭据保存失败")
            } catch RandomIPAuthError.credentialStorage {}
        }
    }

    func testFailedLoginSaveKeepsActivationForRetry() async throws {
        let store = reopen()
        let key = "activation:\(store.deviceId)"
        credentials.rejectWritesWithPrefix = "access:"
        let client = BackendClient(store: store) { _, body, _ in
            try activationReply(XCTUnwrap(body["activation_token"] as? String), redeemed: true)
        }
        do {
            _ = try await client.redeemCard(cardCode: card)
            XCTFail("登录信息未保存时应提示失败")
        } catch RandomIPAuthError.credentialStorage {}
        XCTAssertFalse(reopen().readSession().isReady)
        let pending = try XCTUnwrap(credentials.read(key))
        credentials.rejectWritesWithPrefix = nil
        let retry = BackendClient(store: reopen()) { _, body, _ in
            XCTAssertTrue(body["activation_token"] as? String == pending)
            return try activationReply(pending, redeemed: false)
        }
        let result = try await retry.redeemCard(cardCode: card)
        XCTAssertFalse(result.redeemed)
        XCTAssertTrue(reopen().readSession().isReady)
        XCTAssertNil(credentials.read(key))
    }

    @MainActor
    func testUnverifiedResponseDoesNotReportRecovery() async throws {
        let store = reopen()
        let client = BackendClient(store: store) { _, _, _ in
            try activationReply("mismatched", redeemed: false)
        }
        let model = AppModel(backend: client)
        model.redeemCardCode = card
        await model.redeemCard()
        XCTAssertTrue(model.toastMessage.contains("失败"))
        XCTAssertFalse(model.quotaKnown)
        XCTAssertEqual(model.redeemCardCode, card)
        XCTAssertNotNil(credentials.read("activation:\(store.deviceId)"))
        XCTAssertFalse(reopen().readSession().isReady)
    }

    @MainActor
    func testActivationThenTopUpUsesSavedAccountAndRejectsUncreditedCard() async throws {
        let client = BackendClient(store: reopen()) { _, body, _ in
            try activationReply(XCTUnwrap(body["activation_token"] as? String), redeemed: true)
        }
        let result = try await client.redeemCard(cardCode: card)
        XCTAssertTrue(result.redeemed)
        let restored = reopen()
        let token = try restored.checkedSession().token
        let topUp = BackendClient(store: restored) { _, body, headers in
            XCTAssertTrue(headers["Authorization"] == "Bearer \(token)")
            XCTAssertNil(body["activation_token"])
            return try reply(["redeemed": false, "detail": "卡密无效"])
        }
        let model = AppModel(backend: topUp)
        model.redeemCardCode = card
        await model.redeemCard()
        XCTAssertTrue(model.toastMessage.contains("失败"))
        XCTAssertEqual(model.redeemCardCode, card)
        XCTAssertEqual(model.quotaRemaining, 12.5)
    }

    func testLegacyAccountReconnectsBeforeTopUp() async throws {
        var legacy = RandomIPSession()
        legacy.deviceId = reopen().deviceId
        legacy.userId = 72
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defaults.set(try JSONEncoder().encode(legacy), forKey: "surveycontroller.randomip.session")
        let client = BackendClient(store: reopen()) { url, body, headers in
            if url == authTrialEndpoint {
                XCTAssertEqual(body["user_id"] as? Int, 72)
                return try reply(["user_id": 72, "access_token": "existing", "token_type": "Bearer"])
            }
            XCTAssertEqual(url, cardRedeemEndpoint)
            XCTAssertEqual(headers["Authorization"], "Bearer existing")
            XCTAssertNil(body["activation_token"])
            return try reply(["redeemed": true, "remaining_quota": 25])
        }
        let result = try await client.redeemCard(cardCode: card)
        XCTAssertTrue(result.redeemed)
        XCTAssertEqual(try reopen().checkedSession().remainingQuota, 25)
    }

    func testExistingLoginMigratesBeforeChargingAndSurvivesKeychainFailure() async throws {
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        var legacy = RandomIPSession()
        legacy.deviceId = reopen().deviceId
        legacy.userId = 72
        legacy.token = "existing-login"
        let storageKey = "surveycontroller.randomip.session"
        defaults.set(try JSONEncoder().encode(legacy), forKey: storageKey)
        credentials.rejectWritesWithPrefix = "access:"
        let blocked = BackendClient(store: reopen()) { _, _, _ in
            XCTFail("迁移失败时不能发起充值")
            throw RandomIPAuthError.invalidResponse
        }
        do {
            _ = try await blocked.redeemCard(cardCode: card)
            XCTFail("应报告钥匙串保存失败")
        } catch RandomIPAuthError.credentialStorage {}
        XCTAssertTrue(try reopen().checkedSession().token == legacy.token)
        credentials.rejectWritesWithPrefix = nil
        let retry = BackendClient(store: reopen()) { _, body, headers in
            XCTAssertNil(body["activation_token"])
            XCTAssertTrue(headers["Authorization"] == "Bearer existing-login")
            return try reply(["redeemed": true, "remaining_quota": 25])
        }
        _ = try await retry.redeemCard(cardCode: card)
        let data = try XCTUnwrap(defaults.data(forKey: storageKey))
        XCTAssertNil(data.range(of: Data(legacy.token.utf8)))
        XCTAssertTrue(try reopen().checkedSession().token == legacy.token)
    }

    func testMissingKeychainLoginDoesNotStartNewActivation() async throws {
        let client = BackendClient(store: reopen()) { _, body, _ in
            try activationReply(XCTUnwrap(body["activation_token"] as? String), redeemed: true)
        }
        _ = try await client.redeemCard(cardCode: card)
        credentials.remove(try XCTUnwrap(client.store.readSession().credentialKey))
        let retry = BackendClient(store: reopen()) { _, _, _ in
            XCTFail("钥匙串登录凭据不可用时应保留原账户")
            throw RandomIPAuthError.invalidResponse
        }
        do {
            _ = try await retry.redeemCard(cardCode: card)
            XCTFail("应报告凭据读写失败")
        } catch RandomIPAuthError.credentialStorage {}
        XCTAssertEqual(retry.store.readSession().userId, 73)
    }

    func testOverlappingRedemptionsAreRejected() async throws {
        let store = reopen()
        let started = AsyncStream<Void>.makeStream()
        let resume = AsyncStream<Void>.makeStream()
        let first = BackendClient(store: store) { _, body, _ in
            started.continuation.finish()
            for await _ in resume.stream {}
            return try activationReply(XCTUnwrap(body["activation_token"] as? String), redeemed: true)
        }
        let task = Task { [card] in try await first.redeemCard(cardCode: card) }
        for await _ in started.stream {}
        let second = BackendClient(store: store) { _, _, _ in
            XCTFail("同一时间只能发起一次兑换")
            throw RandomIPAuthError.invalidResponse
        }
        defer { resume.continuation.finish() }
        do {
            _ = try await second.redeemCard(cardCode: card)
            XCTFail("重复兑换应被拦截")
        } catch RandomIPAuthError.redemptionInProgress {}
        resume.continuation.finish()
        let result = try await task.value
        XCTAssertTrue(result.redeemed)
    }

    func testLateResponseCannotOverwriteAnotherAccount() async throws {
        let store = reopen()
        let client = BackendClient(store: store) { _, body, _ in
            let token = try XCTUnwrap(body["activation_token"] as? String)
            var other = RandomIPSession()
            other.deviceId = store.deviceId
            other.userId = 52
            other.token = "other"
            try store.setSession(other, replacing: store.readSession())
            return try activationReply(token, redeemed: true)
        }
        do {
            _ = try await client.redeemCard(cardCode: card)
            XCTFail("应保留已切换的账户")
        } catch RandomIPAuthError.sessionChanged {}
        XCTAssertEqual(reopen().readSession().userId, 52)
        XCTAssertNotNil(credentials.read("activation:\(store.deviceId)"))
    }
}
