// 对标 software/providers/errors.py

import Foundation

/// 问卷平台状态异常基类。
public class SurveyProviderStatusError: Error, LocalizedError, @unchecked Sendable {
    public let message: String
    public init(_ message: String) { self.message = message }
    public var errorDescription: String? { message }
}

public final class SurveyPausedError: SurveyProviderStatusError, @unchecked Sendable {}
public final class SurveyStoppedError: SurveyProviderStatusError, @unchecked Sendable {}
public final class SurveyEnterpriseUnavailableError: SurveyProviderStatusError, @unchecked Sendable {}
public final class SurveyNotOpenError: SurveyProviderStatusError, @unchecked Sendable {}
public final class SurveyProviderUnavailableAtRuntimeError: SurveyProviderStatusError, @unchecked Sendable {}

/// 提交触发智能验证（需换 IP 重试或停止）。
public final class SubmissionVerificationRequiredError: Error, LocalizedError, @unchecked Sendable {
    public let message: String
    public init(_ message: String) { self.message = message }
    public var errorDescription: String? { message }
}

/// 随机 IP 提交代理解不可用。
public struct SubmissionResultUnknownError: Error, LocalizedError, Sendable {
    public let detail: String

    public var errorDescription: String? {
        "提交结果不确定，请核对服务器记录后再运行：\(detail)"
    }
}

public final class SubmitProxyUnavailableError: Error, LocalizedError, @unchecked Sendable {
    public let message: String
    public init(_ message: String) { self.message = message }
    public var errorDescription: String? { message }
}

enum SurveyTime {
    static func beijingFormatter() -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 8 * 3600)
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return formatter
    }

    static func notOpen(_ date: Date) -> SurveyProviderStatusError {
        guard date.timeIntervalSince1970 < 253402272000 else {
            return SurveyProviderStatusError("问卷开放时间超出有效范围")
        }
        return SurveyNotOpenError("该问卷尚未开放，预计开放时间为 \(beijingFormatter().string(from: date))（北京时间）")
    }
}
