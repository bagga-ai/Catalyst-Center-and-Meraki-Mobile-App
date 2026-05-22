import SwiftUI
import Foundation
import Security

private enum AppConfig {
    // Override in Xcode Scheme -> Run -> Arguments -> Environment Variables.
    static let baseURL = URL(
        string: ProcessInfo.processInfo.environment["CATALYST_API_BASE_URL"] ?? "https://10.93.141.48:3040"
    )!
    static let apiKey: String? = {
        let env = ProcessInfo.processInfo.environment
        for key in ["CATALYST_API_KEY", "CATALYST_GATEWAY_API_KEY", "X_API_KEY"] {
            if let value = env[key], !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                return value
            }
        }
        // Dev fallback for the lab MCP gateway when scheme env vars are not propagated.
        return "4vLUQ62h6oTvOEFLHnOMq3nc9kIL1QWxCOMje3KUo3U"
    }()
}

private struct ClusterCard: Codable, Identifiable, Hashable {
    var id: String { name }
    let name: String
    let host: String?
    let healthy: Bool
    let siteCount: Int?
    let deviceCount: Int?
    let clusterVersion: String?
    let clusterType: String?
    let servicesHealthPercent: Double?

    enum CodingKeys: String, CodingKey {
        case name
        case host
        case healthy
        case siteCount = "site_count"
        case deviceCount = "device_count"
        case clusterVersion = "cluster_version"
        case clusterType = "cluster_type"
        case servicesHealthPercent = "services_health_percent"
    }
}

private struct DashboardResponse: Codable {
    let generatedAt: String
    let clusters: [ClusterCard]
    let merakiOrganizations: [MerakiOrganization]

    enum CodingKeys: String, CodingKey {
        case generatedAt = "generated_at"
        case clusters
        case merakiOrganizations = "meraki_organizations"
    }
}

private struct MerakiOrganization: Codable, Identifiable, Hashable {
    var id: String { name }
    let name: String
    let description: String?
    let enabled: Bool
}

private struct ClusterSummaryResponse: Codable {
    let cluster: String
    let siteCount: Int?
    let deviceCount: Int?
    let deviceBreakdown: DeviceBreakdown?
    let networkSummary: NetworkSummary?
    let nonComplianceCount: Int?
    let vulnerabilityCount: Int?
    let issueCounts: IssueCounts?
    let assuranceSummary: AssuranceSummary?

    enum CodingKeys: String, CodingKey {
        case cluster
        case siteCount = "site_count"
        case deviceCount = "device_count"
        case deviceBreakdown = "device_breakdown"
        case networkSummary = "network_summary"
        case nonComplianceCount = "non_compliance_count"
        case vulnerabilityCount = "vulnerability_count"
        case issueCounts = "issue_counts"
        case assuranceSummary = "assurance_summary"
    }
}

private struct DeviceBreakdown: Codable {
    let wirelessLanControllers: Int
    let switches: Int
    let accessPoints: Int
    let routers: Int
    let other: Int

    enum CodingKeys: String, CodingKey {
        case wirelessLanControllers = "wireless_lan_controllers"
        case switches
        case accessPoints = "access_points"
        case routers
        case other
    }
}

private struct NetworkSummary: Codable {
    let uptimePercent: Double
    let timeRange: String

    enum CodingKeys: String, CodingKey {
        case uptimePercent = "uptime_percent"
        case timeRange = "time_range"
    }
}

private struct AssuranceSummary: Codable {
    let deviceHealthPercent: Double?
    let wiredClientHealthPercent: Double?
    let wirelessClientHealthPercent: Double?
    let timeRange: String?

    enum CodingKeys: String, CodingKey {
        case deviceHealthPercent = "device_health_percent"
        case wiredClientHealthPercent = "wired_client_health_percent"
        case wirelessClientHealthPercent = "wireless_client_health_percent"
        case timeRange = "time_range"
    }
}

private struct IssueCounts: Codable {
    let p1: Int
    let p2: Int
    let p3: Int
    let p4: Int
}

private struct DeviceInventoryResponse: Codable {
    let cluster: String
    let category: String
    let count: Int
    let items: [ManagedDevice]
}

private struct ManagedDevice: Codable, Identifiable {
    var id: String { "\(hostname)-\(serial)" }
    let hostname: String
    let ip: String
    let version: String
    let mac: String
    let serial: String
    let platform: String

    var isOnline: Bool {
        ip != "-" && serial != "-"
    }
}

private struct IssuesResponse: Codable {
    let cluster: String
    let counts: IssueCounts
    let total: Int
    let items: [IssueItem]
}

private struct AssuranceSummaryResponse: Codable {
    let cluster: String
    let assuranceSummary: AssuranceSummary
    let issueCounts: IssueCounts?

    enum CodingKeys: String, CodingKey {
        case cluster
        case assuranceSummary = "assurance_summary"
        case issueCounts = "issue_counts"
    }
}

private struct ClientsResponse: Codable {
    let cluster: String
    let total: Int
    let items: [ClientRow]
}

private struct NonComplianceResponse: Codable {
    let cluster: String
    let count: Int
    let items: [NonComplianceItem]
}

private struct NonComplianceItem: Codable, Identifiable {
    var id: String { deviceUuid }
    let deviceUuid: String
    let hostname: String
    let ip: String
    let version: String
    let mac: String
    let serial: String
    let platform: String
    let complianceStatus: String
    let reasons: [String]
    let state: String
    let lastUpdateTime: Int64?

    enum CodingKeys: String, CodingKey {
        case deviceUuid = "device_uuid"
        case hostname
        case ip
        case version
        case mac
        case serial
        case platform
        case complianceStatus = "compliance_status"
        case reasons
        case state
        case lastUpdateTime = "last_update_time"
    }
}

private struct VulnerabilitiesResponse: Codable {
    let cluster: String
    let count: Int
    let items: [VulnerabilityItem]
}

private struct VulnerabilityItem: Codable, Identifiable {
    var id: String { "\(deviceUuid)-\(title)-\(lastUpdateTime ?? 0)" }
    let deviceUuid: String
    let hostname: String
    let ip: String
    let version: String
    let mac: String
    let serial: String
    let platform: String
    let title: String
    let severity: String
    let state: String
    let remediationSupported: Bool
    let lastUpdateTime: Int64?

    enum CodingKeys: String, CodingKey {
        case deviceUuid = "device_uuid"
        case hostname
        case ip
        case version
        case mac
        case serial
        case platform
        case title
        case severity
        case state
        case remediationSupported = "remediation_supported"
        case lastUpdateTime = "last_update_time"
    }
}

private struct ClientRow: Codable, Identifiable {
    let id: String
    let name: String
    let lastCheck: String
    let traffic: String
    let type: String
    let status: String

    enum CodingKeys: String, CodingKey {
        case id
        case name
        case lastCheck = "last_check"
        case traffic
        case type
        case status
    }
}

private struct IssueItem: Codable, Identifiable {
    var id: String { issueId }
    let issueId: String
    let name: String
    let priority: String
    let severity: String
    let status: String
    let timestamp: String

    enum CodingKeys: String, CodingKey {
        case issueId = "id"
        case name
        case priority
        case severity
        case status
        case timestamp
    }
}

private struct MCPInsightMetric: Identifiable {
    let id: String
    let label: String
    let value: String
}

private struct MCPInsights {
    let headline: String
    let keyMetrics: [MCPInsightMetric]
    let topFindings: [String]
    let recommendedActions: [String]
    let source: String?
}

private enum InsightScope {
    case devices
    case clients
    case catalystCenter
}

private final class APIClient {
    static let shared = APIClient()
    private typealias JSONDictionary = [String: Any]
    private enum APIEndpoint: String {
        case networkDevice = "/dna/intent/api/v1/network-device"
        case issues = "/dna/intent/api/v1/issues"
        case site = "/dna/intent/api/v1/site"
        case siteHealth = "/dna/intent/api/v1/site-health"
        case clientHealth = "/dna/intent/api/v1/client-health"
        case compliance = "/dna/intent/api/v1/compliance"
        case complianceDetail = "/dna/intent/api/v1/compliance/detail"
        case deviceHealth = "/dna/intent/api/v1/device-health"
    }

    private struct ClusterDescriptor: Hashable {
        let name: String
        let host: String?
        let version: String?
        let clusterType: String?
        let healthy: Bool
    }

    private final class DevelopmentTLSDelegate: NSObject, URLSessionDelegate {
        private let allowedHost = "10.93.141.48"

        func urlSession(
            _ session: URLSession,
            didReceive challenge: URLAuthenticationChallenge,
            completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void
        ) {
            guard
                challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust,
                challenge.protectionSpace.host == allowedHost,
                let trust = challenge.protectionSpace.serverTrust
            else {
                completionHandler(.performDefaultHandling, nil)
                return
            }

            completionHandler(.useCredential, URLCredential(trust: trust))
        }
    }

    private let session: URLSession

    private init() {
        session = URLSession(
            configuration: .default,
            delegate: DevelopmentTLSDelegate(),
            delegateQueue: nil
        )
    }

    private func request(path: String, method: String = "GET", body: Data? = nil) throws -> URLRequest {
        let url = AppConfig.baseURL.appendingPathComponent(path)
        var req = URLRequest(url: url)
        req.httpMethod = method
        req.setValue("application/json", forHTTPHeaderField: "Accept")
        if body != nil {
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        if let key = AppConfig.apiKey, !key.isEmpty {
            req.setValue(key, forHTTPHeaderField: "X-API-Key")
        }
        req.httpBody = body
        return req
    }

    func fetchDashboard() async throws -> DashboardResponse {
        let platformsPayload = try await getJSON(path: "api/v1/platforms")
        let descriptors = extractClusterDescriptors(from: platformsPayload)
        let merakiOrganizations = extractMerakiOrganizations(from: platformsPayload)

        let cards = descriptors
            .map { descriptor in
                ClusterCard(
                    name: descriptor.name,
                    host: descriptor.host,
                    healthy: descriptor.healthy,
                    siteCount: nil,
                    deviceCount: nil,
                    clusterVersion: descriptor.version,
                    clusterType: descriptor.clusterType,
                    servicesHealthPercent: nil
                )
            }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }

        return DashboardResponse(
            generatedAt: ISO8601DateFormatter().string(from: Date()),
            clusters: cards,
            merakiOrganizations: merakiOrganizations
        )
    }

    func fetchDashboardCardDetails(for card: ClusterCard) async throws -> ClusterCard {
        async let sitesPayload = query(.site, clusterName: card.name, includeInsights: false)
        async let devicesPayload = query(.networkDevice, clusterName: card.name, includeInsights: false)
        async let siteHealthPayload = query(.siteHealth, clusterName: card.name, includeInsights: false)

        return ClusterCard(
            name: card.name,
            host: card.host,
            healthy: card.healthy,
            siteCount: extractBestCount(from: try await sitesPayload),
            deviceCount: extractBestCount(from: try await devicesPayload),
            clusterVersion: card.clusterVersion,
            clusterType: card.clusterType,
            servicesHealthPercent: extractServiceHealthPercent(from: try await siteHealthPayload)
        )
    }

    func fetchClusterSummary(_ clusterName: String) async throws -> ClusterSummaryResponse {
        async let sitesPayload = try? query(.site, clusterName: clusterName)
        async let devicesPayload = try? query(.networkDevice, clusterName: clusterName)
        async let siteHealthPayload = try? query(.siteHealth, clusterName: clusterName)
        async let issuesPayload = try? query(.issues, clusterName: clusterName)
        async let clientsPayload = try? query(.clientHealth, clusterName: clusterName)
        async let compliancePayload = try? query(.compliance, clusterName: clusterName)
        async let complianceDetailPayload = try? query(.complianceDetail, clusterName: clusterName)
        async let deviceHealthPayload = try? query(.deviceHealth, clusterName: clusterName)

        let devices = extractDevices(from: await devicesPayload)
        let issues = extractIssues(from: await issuesPayload)
        let complianceItems = extractComplianceItems(from: await compliancePayload)
        let vulnerabilityItems = extractVulnerabilityItems(from: await complianceDetailPayload)

        return ClusterSummaryResponse(
            cluster: clusterName,
            siteCount: extractBestCount(from: await sitesPayload),
            deviceCount: devices.isEmpty ? nil : devices.count,
            deviceBreakdown: buildDeviceBreakdown(from: devices),
            networkSummary: buildNetworkSummary(from: await siteHealthPayload),
            nonComplianceCount: extractNonComplianceCount(from: complianceItems),
            vulnerabilityCount: vulnerabilityItems.isEmpty ? nil : vulnerabilityItems.count,
            issueCounts: buildIssueCounts(from: issues),
            assuranceSummary: buildAssuranceSummary(
                deviceHealthPayload: await deviceHealthPayload,
                clientsPayload: await clientsPayload
            )
        )
    }

    func fetchOverviewSection(clusterName: String) async throws -> ClusterSummaryResponse {
        async let sitesPayload = try query(.site, clusterName: clusterName)
        async let devicesPayload = try query(.networkDevice, clusterName: clusterName)
        async let siteHealthPayload = try query(.siteHealth, clusterName: clusterName)

        let devices = extractDevices(from: try await devicesPayload)
        return ClusterSummaryResponse(
            cluster: clusterName,
            siteCount: extractBestCount(from: try await sitesPayload),
            deviceCount: devices.isEmpty ? nil : devices.count,
            deviceBreakdown: buildDeviceBreakdown(from: devices),
            networkSummary: buildNetworkSummary(from: try await siteHealthPayload),
            nonComplianceCount: nil,
            vulnerabilityCount: nil,
            issueCounts: nil,
            assuranceSummary: nil
        )
    }

    func makeEmptyClusterSummary(clusterName: String) -> ClusterSummaryResponse {
        ClusterSummaryResponse(
            cluster: clusterName,
            siteCount: nil,
            deviceCount: nil,
            deviceBreakdown: nil,
            networkSummary: nil,
            nonComplianceCount: nil,
            vulnerabilityCount: nil,
            issueCounts: nil,
            assuranceSummary: nil
        )
    }

    func fetchDeviceInventory(clusterName: String, category: String) async throws -> DeviceInventoryResponse {
        let payload = try await query(.networkDevice, clusterName: clusterName)
        let filtered = extractDevices(from: payload).filter { deviceCategory(for: $0) == deviceCategoryKey(for: category) }
        return DeviceInventoryResponse(cluster: clusterName, category: category, count: filtered.count, items: filtered)
    }

    func fetchIssues(clusterName: String) async throws -> IssuesResponse {
        let payload = try await query(.issues, clusterName: clusterName)
        let items = extractIssues(from: payload)
        return IssuesResponse(cluster: clusterName, counts: buildIssueCounts(from: items), total: items.count, items: items)
    }

    func fetchAssuranceSummary(clusterName: String) async throws -> AssuranceSummaryResponse {
        async let deviceHealthPayload = try? query(.deviceHealth, clusterName: clusterName)
        async let clientsPayload = try? query(.clientHealth, clusterName: clusterName)
        async let issuesPayload = try? query(.issues, clusterName: clusterName)

        return AssuranceSummaryResponse(
            cluster: clusterName,
            assuranceSummary: buildAssuranceSummary(
                deviceHealthPayload: await deviceHealthPayload,
                clientsPayload: await clientsPayload
            ) ?? AssuranceSummary(
                deviceHealthPercent: nil,
                wiredClientHealthPercent: nil,
                wirelessClientHealthPercent: nil,
                timeRange: nil
            ),
            issueCounts: buildIssueCounts(from: extractIssues(from: await issuesPayload))
        )
    }

    func fetchClients(clusterName: String) async throws -> ClientsResponse {
        let payload = try await query(.clientHealth, clusterName: clusterName)
        let items = extractClients(from: payload)
        return ClientsResponse(cluster: clusterName, total: items.count, items: items)
    }

    func fetchNonCompliance(clusterName: String) async throws -> NonComplianceResponse {
        let payload = try await query(.compliance, clusterName: clusterName)
        let items = extractNonComplianceItems(from: payload)
        return NonComplianceResponse(cluster: clusterName, count: items.count, items: items)
    }

    func fetchVulnerabilities(clusterName: String) async throws -> VulnerabilitiesResponse {
        let payload = try await query(.complianceDetail, clusterName: clusterName)
        let items = extractVulnerabilityItems(from: payload)
        return VulnerabilitiesResponse(cluster: clusterName, count: items.count, items: items)
    }

    func fetchInsights(scope: InsightScope, clusterName: String? = nil) async throws -> MCPInsights? {
        let targetCluster = clusterName ?? "all"

        switch scope {
        case .devices:
            let payload = try await query(.networkDevice, clusterName: targetCluster)
            return extractInsights(from: payload)
        case .clients:
            let payload = try await query(.clientHealth, clusterName: targetCluster)
            return extractInsights(from: payload)
        case .catalystCenter:
            async let issuesPayload = try query(.issues, clusterName: targetCluster)
            async let vulnerabilitiesPayload = try query(.complianceDetail, clusterName: targetCluster)
            async let deviceHealthPayload = try query(.deviceHealth, clusterName: targetCluster)
            async let clientHealthPayload = try query(.clientHealth, clusterName: targetCluster)

            let issues = extractIssues(from: try await issuesPayload)
            let vulnerabilities = extractVulnerabilityItems(from: try await vulnerabilitiesPayload)
            let assurance = buildAssuranceSummary(
                deviceHealthPayload: try await deviceHealthPayload,
                clientsPayload: try await clientHealthPayload
            )

            let issueCount = issues.count
            let vulnerabilityCount = vulnerabilities.count
            let deviceHealth = assurance?.deviceHealthPercent
            let wirelessHealth = assurance?.wirelessClientHealthPercent
            let wiredHealth = assurance?.wiredClientHealthPercent

            let metrics = [
                MCPInsightMetric(id: "issues", label: "Open Issues", value: "\(issueCount)"),
                MCPInsightMetric(id: "vulnerabilities", label: "Vulnerabilities", value: "\(vulnerabilityCount)"),
                MCPInsightMetric(id: "device_health", label: "Device Health", value: percentageText(deviceHealth)),
                MCPInsightMetric(id: "wireless_health", label: "Wireless Health", value: percentageText(wirelessHealth)),
                MCPInsightMetric(id: "wired_health", label: "Wired Health", value: percentageText(wiredHealth)),
            ]

            var findings: [String] = []
            if issueCount > 0 {
                findings.append("\(issueCount) open issue(s) need attention across this Catalyst Center.")
            }
            if vulnerabilityCount > 0 {
                findings.append("\(vulnerabilityCount) vulnerability or PSIRT item(s) are currently reported.")
            }
            if let deviceHealth, deviceHealth < 90 {
                findings.append("Average device health is \(percentageText(deviceHealth)), below the healthy target range.")
            }
            if let wirelessHealth, wirelessHealth >= 0, wirelessHealth < 90 {
                findings.append("Wireless client health is \(percentageText(wirelessHealth)).")
            }
            if let wiredHealth, wiredHealth >= 0, wiredHealth < 90 {
                findings.append("Wired client health is \(percentageText(wiredHealth)).")
            }

            var actions: [String] = []
            if issueCount > 0 {
                actions.append("Review the active issues list first, starting with the highest priority items.")
            }
            if vulnerabilityCount > 0 {
                actions.append("Inspect PSIRT and vulnerability findings and confirm remediation options.")
            }
            if let deviceHealth, deviceHealth < 90 {
                actions.append("Use the assurance summary to identify unhealthy devices and client experience hotspots.")
            }
            if actions.isEmpty {
                actions.append("Continue monitoring issues, vulnerabilities, and assurance trends for changes.")
            }

            return MCPInsights(
                headline: "Catalyst Center summary across issues, vulnerabilities, and assurance.",
                keyMetrics: metrics,
                topFindings: findings,
                recommendedActions: actions,
                source: "local-summary"
            )
        }
    }

    func fetchAlertInsights(issue: IssueItem, clusterName: String) async -> MCPInsights {
        let name = issue.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Selected alert" : issue.name
        let keywords = alertKeywords(from: issue)

        let metrics = [
            MCPInsightMetric(id: "priority", label: "Priority", value: issue.priority.isEmpty ? "-" : issue.priority),
            MCPInsightMetric(id: "severity", label: "Severity", value: issue.severity.isEmpty ? "-" : issue.severity),
            MCPInsightMetric(id: "status", label: "Status", value: issue.status.isEmpty ? "-" : issue.status),
            MCPInsightMetric(id: "cluster", label: "Cluster", value: clusterName),
        ]

        var findings = [
            "\(name) is currently marked \(issue.status.lowercased()) with severity \(issue.severity.lowercased())."
        ]
        if !keywords.isEmpty {
            findings.append("The alert pattern suggests a likely focus area around \(keywords.joined(separator: ", ")).")
        }
        if issue.priority.uppercased() == "P1" || issue.severity.lowercased().contains("critical") {
            findings.append("This alert should be treated as an immediate service-impacting condition until proven otherwise.")
        }

        return MCPInsights(
            headline: "Recommended fix path for this alert.",
            keyMetrics: metrics,
            topFindings: findings,
            recommendedActions: recommendedActions(for: issue, clusterName: clusterName),
            source: "local-remediation"
        )
    }

    private func getJSON(path: String) async throws -> Any {
        let req = try request(path: path)
        let (data, response) = try await session.data(for: req)
        try validate(response: response, data: data)
        return try JSONSerialization.jsonObject(with: data)
    }

    private func query(
        _ endpoint: APIEndpoint,
        clusterName: String,
        includeInsights: Bool = true,
        includeRaw: Bool = false
    ) async throws -> Any {
        let body: JSONDictionary = [
            "channel": "mobile",
            "source": "catalyst",
            "scope": [
                "catalyst_cluster": clusterName
            ],
            "api_endpoint": endpoint.rawValue,
            "include_raw": includeRaw,
            "include_insights": includeInsights,
        ]
        let data = try JSONSerialization.data(withJSONObject: body)
        let req = try request(path: "api/v1/query", method: "POST", body: data)
        let (responseData, response) = try await session.data(for: req)
        try validate(response: response, data: responseData)
        return try JSONSerialization.jsonObject(with: responseData)
    }

    private func validate(response: URLResponse, data: Data) throws {
        guard let http = response as? HTTPURLResponse else {
            throw URLError(.badServerResponse)
        }
        guard (200...299).contains(http.statusCode) else {
            if http.statusCode == 401 {
                throw NSError(
                    domain: "API",
                    code: http.statusCode,
                    userInfo: [NSLocalizedDescriptionKey: "Unauthorized. Set the CATALYST_API_KEY environment variable for the app scheme."]
                )
            }
            let body = String(data: data, encoding: .utf8) ?? ""
            throw NSError(domain: "API", code: http.statusCode, userInfo: [NSLocalizedDescriptionKey: body])
        }
    }

    private func extractClusterDescriptors(from payload: Any) -> [ClusterDescriptor] {
        var descriptorsByName: [String: ClusterDescriptor] = [:]

        func addDescriptor(name: String, data: JSONDictionary?) {
            let cleaned = name.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !cleaned.isEmpty else { return }
            let lower = cleaned.lowercased()
            if ["catalyst", "clusters", "platforms", "sources", "mobile"].contains(lower) {
                return
            }

            let host = data.flatMap { firstString(in: $0, keys: ["host", "hostname", "ip", "url", "base_url", "server"]) }
            let version = data.flatMap { firstString(in: $0, keys: ["version", "cluster_version", "release"]) }
            let clusterType = data.flatMap { firstString(in: $0, keys: ["cluster_type", "topology", "node_type", "type"]) }
            let healthy = data.flatMap { boolValue(in: $0, keys: ["healthy", "connected", "reachable", "enabled"]) }
                ?? !(firstString(in: data ?? [:], keys: ["status", "state"])?.lowercased().contains("down") ?? false)

            descriptorsByName[cleaned] = ClusterDescriptor(
                name: cleaned,
                host: host,
                version: version,
                clusterType: clusterType,
                healthy: healthy
            )
        }

        collectClusterDescriptors(node: payload, sink: addDescriptor)
        return descriptorsByName.values.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    private func extractInsights(from payload: Any?) -> MCPInsights? {
        guard
            let root = payload as? JSONDictionary,
            let insightDict = root["insights"] as? JSONDictionary,
            let headline = firstString(in: insightDict, keys: ["headline"])
        else {
            return nil
        }

        let metricsDict = insightDict["key_metrics"] as? JSONDictionary ?? [:]
        let metrics = metricsDict
            .map { key, value in
                MCPInsightMetric(
                    id: key,
                    label: prettifyMetricKey(key),
                    value: metricValueText(value)
                )
            }
            .sorted { $0.label < $1.label }

        let topFindings = compactStrings(in: insightDict, keys: ["top_findings"])
        let recommendedActions = compactStrings(in: insightDict, keys: ["recommended_actions"])

        return MCPInsights(
            headline: headline,
            keyMetrics: metrics,
            topFindings: topFindings,
            recommendedActions: recommendedActions,
            source: firstString(in: insightDict, keys: ["source"])
        )
    }

    private func extractMerakiOrganizations(from payload: Any) -> [MerakiOrganization] {
        guard
            let root = payload as? JSONDictionary,
            let platforms = root["platforms"] as? JSONDictionary,
            let meraki = platforms["meraki"] as? JSONDictionary,
            let organizations = meraki["organizations"] as? [Any]
        else {
            return []
        }

        return organizations.compactMap { item in
            guard let dict = item as? JSONDictionary else { return nil }
            guard let name = firstString(in: dict, keys: ["name"]) else { return nil }
            return MerakiOrganization(
                name: name,
                description: firstString(in: dict, keys: ["description"]),
                enabled: boolValue(in: dict, keys: ["enabled"]) ?? true
            )
        }
        .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    private func collectClusterDescriptors(
        node: Any,
        sink: (_ name: String, _ data: JSONDictionary?) -> Void
    ) {
        if let dict = node as? JSONDictionary {
            if let name = firstString(in: dict, keys: ["cluster", "cluster_name", "name", "display_name", "displayName"]) {
                sink(name, dict)
            }

            for (key, value) in dict {
                if let valueDict = value as? JSONDictionary {
                    if let derivedName = firstString(in: valueDict, keys: ["cluster", "cluster_name", "name", "display_name", "displayName"]) {
                        sink(derivedName, valueDict)
                    } else if !["response", "items", "data", "platforms", "catalyst", "sources"].contains(key.lowercased()) {
                        sink(key, valueDict)
                    }
                    collectClusterDescriptors(node: valueDict, sink: sink)
                } else if let array = value as? [Any] {
                    collectClusterDescriptors(node: array, sink: sink)
                }
            }
        } else if let array = node as? [Any] {
            for item in array {
                collectClusterDescriptors(node: item, sink: sink)
            }
        }
    }

    private func alertKeywords(from issue: IssueItem) -> [String] {
        let text = "\(issue.name) \(issue.severity) \(issue.status)".lowercased()
        var keywords: [String] = []

        if text.contains("wireless") || text.contains("ap ") || text.contains("ssid") || text.contains("wlan") {
            keywords.append("wireless connectivity")
        }
        if text.contains("switch") || text.contains("port") || text.contains("link") || text.contains("interface") {
            keywords.append("switching or port state")
        }
        if text.contains("dhcp") || text.contains("ip address") || text.contains("address pool") {
            keywords.append("dhcp or addressing")
        }
        if text.contains("radius") || text.contains("aaa") || text.contains("dot1x") || text.contains("tacacs") || text.contains("auth") {
            keywords.append("authentication")
        }
        if text.contains("cpu") || text.contains("memory") || text.contains("resource") || text.contains("utilization") {
            keywords.append("resource pressure")
        }
        if text.contains("psirt") || text.contains("vuln") || text.contains("cve") || text.contains("advisory") {
            keywords.append("software vulnerability")
        }
        if text.contains("reachability") || text.contains("unreachable") || text.contains("down") || text.contains("heartbeat") {
            keywords.append("reachability")
        }

        return keywords
    }

    private func recommendedActions(for issue: IssueItem, clusterName: String) -> [String] {
        let text = "\(issue.name) \(issue.severity) \(issue.status)".lowercased()
        var actions: [String] = []

        if text.contains("wireless") || text.contains("ap ") || text.contains("ssid") || text.contains("wlan") {
            actions.append("Inspect the affected AP, WLAN, or SSID health in \(clusterName) and confirm the radios are up, joined, and serving clients.")
            actions.append("Check RF interference, channel utilization, and recent client failure reasons before changing configuration.")
            actions.append("Validate the WLAN or policy profile mapping, then bounce the affected AP or reapply the SSID only if the fault is persistent.")
        } else if text.contains("switch") || text.contains("port") || text.contains("link") || text.contains("interface") {
            actions.append("Open the impacted switch or interface details and confirm link state, errors, duplex, speed, and err-disable conditions.")
            actions.append("Verify cabling, optics, PoE state, and the upstream neighbor before making software changes.")
            actions.append("If the port is misconfigured, correct VLAN, trunk, or port-channel settings and monitor whether the alert clears.")
        } else if text.contains("dhcp") || text.contains("ip address") || text.contains("address pool") {
            actions.append("Validate DHCP scope capacity, helper addresses, VLAN association, and any recent IP conflict events.")
            actions.append("Check whether the impacted clients can renew leases successfully and whether the gateway is reachable from that segment.")
            actions.append("Resolve scope exhaustion or helper misconfiguration first, then retest client onboarding.")
        } else if text.contains("radius") || text.contains("aaa") || text.contains("dot1x") || text.contains("tacacs") || text.contains("auth") {
            actions.append("Verify the authentication server is reachable from the network device and confirm shared secrets, certificates, and policy mapping.")
            actions.append("Review recent failed authentication attempts to separate credential issues from transport or policy failures.")
            actions.append("After correcting the AAA path, trigger a fresh client or device auth attempt and confirm the alert stops recurring.")
        } else if text.contains("cpu") || text.contains("memory") || text.contains("resource") || text.contains("utilization") {
            actions.append("Check the affected device for sustained CPU or memory spikes, recent process crashes, and control-plane instability.")
            actions.append("Correlate the alert with topology changes, storms, or software defects before considering a restart.")
            actions.append("If usage remains elevated, move toward the recommended software update or TAC workflow for the platform.")
        } else if text.contains("psirt") || text.contains("vuln") || text.contains("cve") || text.contains("advisory") {
            actions.append("Review the vulnerable software version against the Cisco advisory and identify the exact remediation release or SMU.")
            actions.append("Confirm device exposure and maintenance window readiness, then patch or remediate the affected nodes first.")
            actions.append("Re-scan after remediation to verify the advisory no longer appears in compliance detail.")
        } else if text.contains("reachability") || text.contains("unreachable") || text.contains("down") || text.contains("heartbeat") {
            actions.append("Verify management reachability, routing, DNS, and certificate or token validity between Catalyst Center and the affected target.")
            actions.append("Check whether the target device or service is actually down versus blocked by firewall, ACL, or path issues.")
            actions.append("Restore reachability first, then refresh telemetry and confirm the alert clears in the next polling cycle.")
        } else {
            actions.append("Start with the impacted object's recent telemetry, event timeline, and related assurance signals to confirm the real blast radius.")
            actions.append("Validate whether the condition is configuration-driven, transport-related, or software-related before making changes.")
            actions.append("After the suspected fix, watch the alert status and timestamp to confirm it clears instead of flapping.")
        }

        if issue.priority.uppercased() == "P1" || issue.severity.lowercased().contains("critical") {
            actions.insert("Treat this as a highest-priority incident: stabilize service first, then capture evidence before broader remediation.", at: 0)
        }

        return actions
    }

    private func extractBestCount(from payload: Any?) -> Int? {
        if let records = extractRecords(from: payload), !records.isEmpty {
            return records.count
        }
        guard let payload else { return nil }
        var candidates: [Int] = []

        func walk(_ node: Any) {
            if let dict = node as? JSONDictionary {
                for key in ["count", "totalCount", "total", "size", "responseCount"] {
                    if let value = intValue(dict[key]) {
                        candidates.append(value)
                    }
                }
                for key in ["response", "items", "data"] {
                    if let list = dict[key] as? [Any] {
                        candidates.append(list.count)
                    }
                }
                for value in dict.values {
                    walk(value)
                }
            } else if let array = node as? [Any] {
                candidates.append(array.count)
                for item in array {
                    walk(item)
                }
            }
        }

        walk(payload)
        return candidates.max()
    }

    private func extractDevices(from payload: Any?) -> [ManagedDevice] {
        collectCandidateObjects(from: payload, preferRecords: true) { dict in
            firstString(in: dict, keys: ["hostname", "name", "managementIpAddress", "ipAddress", "platformId", "serialNumber"]) != nil
        }
        .map { dict in
            ManagedDevice(
                hostname: firstString(in: dict, keys: ["hostname", "name"]) ?? "Unknown",
                ip: firstString(in: dict, keys: ["managementIpAddress", "ipAddress", "ip"]) ?? "-",
                version: firstString(in: dict, keys: ["softwareVersion", "version"]) ?? "-",
                mac: firstString(in: dict, keys: ["macAddress", "mac"]) ?? "-",
                serial: firstString(in: dict, keys: ["serialNumber", "serial"]) ?? "-",
                platform: firstString(in: dict, keys: ["platformId", "series", "platform"]) ?? "-"
            )
        }
    }

    private func extractIssues(from payload: Any?) -> [IssueItem] {
        collectCandidateObjects(from: payload, preferRecords: true) { dict in
            firstString(in: dict, keys: ["issueId", "id", "issueName", "summary", "severity", "priority"]) != nil
        }
        .enumerated()
        .map { index, dict in
            IssueItem(
                issueId: firstString(in: dict, keys: ["issueId", "id"]) ?? "issue-\(index + 1)",
                name: firstString(in: dict, keys: ["name", "issueName", "summary", "title"]) ?? "Issue",
                priority: priorityBucket(firstString(in: dict, keys: ["priority", "severity", "impact"]) ?? ""),
                severity: firstString(in: dict, keys: ["severity", "priority"]) ?? "-",
                status: firstString(in: dict, keys: ["issueStatus", "status", "state"]) ?? "-",
                timestamp: formatTimestamp(from: dict) ?? "-"
            )
        }
    }

    private func extractClients(from payload: Any?) -> [ClientRow] {
        guard let payload else { return [] }
        let rows = collectCandidateObjects(from: payload, preferRecords: true) { dict in
            dict["scoreDetail"] != nil || firstString(in: dict, keys: ["siteId"]) != nil
        }
        .flatMap { dict -> [ClientRow] in
            let details = (dict["scoreDetail"] as? [Any]) ?? []
            return details.compactMap { item in
                guard let scoreDict = item as? JSONDictionary else { return nil }
                let category = scoreCategoryValue(in: scoreDict).lowercased()
                guard ["all", "wired", "wireless"].contains(category) else { return nil }
                let count = intValue(firstNumber(in: scoreDict, keys: ["clientCount", "clientUniqueCount"])) ?? 0
                let score = firstNumber(in: scoreDict, keys: ["scoreValue"])
                return ClientRow(
                    id: category,
                    name: category == "all" ? "All Clients" : "\(category.capitalized) Clients",
                    lastCheck: formatTimeWindow(from: scoreDict) ?? "Latest sample",
                    traffic: "\(count) clients",
                    type: category,
                    status: statusLabel(for: score)
                )
            }
        }

        var deduped: [String: ClientRow] = [:]
        for row in rows {
            deduped[row.id] = row
        }
        return ["all", "wired", "wireless"].compactMap { deduped[$0] }
    }

    private func extractComplianceItems(from payload: Any?) -> [JSONDictionary] {
        let recordItems = collectCandidateObjects(from: payload, preferRecords: true) { dict in
            firstString(in: dict, keys: ["complianceStatus", "status", "complianceType", "deviceUuid"]) != nil
        }
        if !recordItems.isEmpty {
            return recordItems
        }
        return extractRawCatalystResponses(from: payload).filter {
            firstString(in: $0, keys: ["complianceStatus", "status", "complianceType", "deviceUuid"]) != nil
        }
    }

    private func extractNonComplianceItems(from payload: Any?) -> [NonComplianceItem] {
        extractComplianceItems(from: payload)
            .filter {
                let status = firstString(in: $0, keys: ["complianceStatus", "status"])?.uppercased() ?? ""
                return status.contains("NON_COMPLIANT") || status.contains("WARNING")
            }
            .enumerated()
            .map { index, dict in
                NonComplianceItem(
                    deviceUuid: firstString(in: dict, keys: ["deviceUuid", "id"]) ?? "device-\(index + 1)",
                    hostname: firstString(in: dict, keys: ["hostname", "deviceName", "name"]) ?? "Unknown",
                    ip: firstString(in: dict, keys: ["managementIpAddress", "ipAddress", "ip"]) ?? "-",
                    version: firstString(in: dict, keys: ["softwareVersion", "version"]) ?? "-",
                    mac: firstString(in: dict, keys: ["macAddress", "mac"]) ?? "-",
                    serial: firstString(in: dict, keys: ["serialNumber", "serial"]) ?? "-",
                    platform: firstString(in: dict, keys: ["platformId", "series", "platform"]) ?? "-",
                    complianceStatus: firstString(in: dict, keys: ["complianceStatus", "status"]) ?? "NON_COMPLIANT",
                    reasons: compactStrings(in: dict, keys: ["reason", "reasons", "complianceType"]).ifEmpty(["Not provided"]),
                    state: firstString(in: dict, keys: ["state", "status"]) ?? "UNKNOWN",
                    lastUpdateTime: int64Value(firstNumber(in: dict, keys: ["lastUpdateTime", "updatedAt", "timestamp"]))
                )
            }
    }

    private func extractVulnerabilityItems(from payload: Any?) -> [VulnerabilityItem] {
        extractComplianceItems(from: payload)
            .filter {
                let type = firstString(in: $0, keys: ["complianceType", "type"])?.uppercased() ?? ""
                return type.contains("PSIRT") || type.contains("VULN")
            }
            .enumerated()
            .map { index, dict in
                VulnerabilityItem(
                    deviceUuid: firstString(in: dict, keys: ["deviceUuid", "id"]) ?? "device-\(index + 1)",
                    hostname: firstString(in: dict, keys: ["hostname", "deviceName", "name"]) ?? hostnameForDevice(
                        uuid: firstString(in: dict, keys: ["deviceUuid", "id"]),
                        from: payload
                    ) ?? "Unknown",
                    ip: firstString(in: dict, keys: ["managementIpAddress", "ipAddress", "ip"]) ?? "-",
                    version: firstString(in: dict, keys: ["softwareVersion", "version"]) ?? "-",
                    mac: firstString(in: dict, keys: ["macAddress", "mac"]) ?? "-",
                    serial: firstString(in: dict, keys: ["serialNumber", "serial"]) ?? "-",
                    platform: firstString(in: dict, keys: ["platformId", "series", "platform"]) ?? "-",
                    title: firstString(in: dict, keys: ["title", "name", "complianceType"]) ?? "Vulnerability",
                    severity: firstString(in: dict, keys: ["severity", "status"]) ?? "-",
                    state: firstString(in: dict, keys: ["state", "status"]) ?? "UNKNOWN",
                    remediationSupported: boolValue(in: dict, keys: ["remediationSupported"]) ?? false,
                    lastUpdateTime: int64Value(firstNumber(in: dict, keys: ["lastUpdateTime", "updatedAt", "timestamp"]))
                )
            }
    }

    private func buildDeviceBreakdown(from devices: [ManagedDevice]) -> DeviceBreakdown? {
        guard !devices.isEmpty else { return nil }
        var counts = ["wireless_lan_controllers": 0, "switches": 0, "access_points": 0, "routers": 0, "other": 0]
        for device in devices {
            counts[deviceCategory(for: device), default: 0] += 1
        }
        return DeviceBreakdown(
            wirelessLanControllers: counts["wireless_lan_controllers"] ?? 0,
            switches: counts["switches"] ?? 0,
            accessPoints: counts["access_points"] ?? 0,
            routers: counts["routers"] ?? 0,
            other: counts["other"] ?? 0
        )
    }

    private func buildNetworkSummary(from payload: Any?) -> NetworkSummary? {
        let items = collectCandidateObjects(from: payload, preferRecords: true) { dict in
            firstNumber(in: dict, keys: ["networkHealthAverage", "healthyNetworkDevicePercentage", "healthyClientsPercentage"]) != nil
        }
        guard !items.isEmpty else { return nil }

        let averages = items.compactMap { firstNumber(in: $0, keys: ["networkHealthAverage"]) }
        let deviceHealth = items.compactMap { firstNumber(in: $0, keys: ["healthyNetworkDevicePercentage"]) }
        let clientHealth = items.compactMap { firstNumber(in: $0, keys: ["healthyClientsPercentage"]) }
        let combined = (averages + deviceHealth + clientHealth).filter { $0 >= 0 && $0 <= 100 }
        guard !combined.isEmpty else { return nil }

        let uptimePercent = round((combined.reduce(0, +) / Double(combined.count)) * 10) / 10
        return NetworkSummary(uptimePercent: uptimePercent, timeRange: "Latest site health")
    }

    private func extractServiceHealthPercent(from payload: Any?) -> Double? {
        guard let summary = buildNetworkSummary(from: payload) else { return nil }
        return summary.uptimePercent
    }

    private func buildIssueCounts(from issues: [IssueItem]) -> IssueCounts {
        var counts = ["P1": 0, "P2": 0, "P3": 0, "P4": 0]
        for issue in issues {
            counts[issue.priority.uppercased(), default: 0] += 1
        }
        return IssueCounts(
            p1: counts["P1"] ?? 0,
            p2: counts["P2"] ?? 0,
            p3: counts["P3"] ?? 0,
            p4: counts["P4"] ?? 0
        )
    }

    private func buildAssuranceSummary(deviceHealthPayload: Any?, clientsPayload: Any?) -> AssuranceSummary? {
        let deviceHealth = extractPercentage(from: deviceHealthPayload, preferredKeys: ["overallHealth", "health", "healthScore", "deviceHealth"])
        let wireless = extractClientHealth(from: clientsPayload, matching: "wireless")
        let wired = extractClientHealth(from: clientsPayload, matching: "wired")
        if deviceHealth == nil && wireless == nil && wired == nil {
            return nil
        }
        return AssuranceSummary(
            deviceHealthPercent: deviceHealth,
            wiredClientHealthPercent: wired,
            wirelessClientHealthPercent: wireless,
            timeRange: "Available now"
        )
    }

    private func extractNonComplianceCount(from items: [JSONDictionary]) -> Int? {
        guard !items.isEmpty else { return nil }
        return items.filter {
            let status = firstString(in: $0, keys: ["complianceStatus", "status"])?.uppercased() ?? ""
            return status.contains("NON_COMPLIANT") || status.contains("WARNING")
        }.count
    }

    private func extractVulnerabilityCount(from items: [JSONDictionary]) -> Int? {
        guard !items.isEmpty else { return nil }
        return items.filter {
            let type = firstString(in: $0, keys: ["complianceType", "type"])?.uppercased() ?? ""
            return type.contains("PSIRT") || type.contains("VULN")
        }.count
    }

    private func extractPercentage(from payload: Any?, preferredKeys: [String]) -> Double? {
        let values = collectCandidateObjects(from: payload, preferRecords: true) { dict in
            firstNumber(in: dict, keys: preferredKeys) != nil
        }
        .compactMap { firstNumber(in: $0, keys: preferredKeys) }
        .filter { $0 >= 0 && $0 <= 100 }

        guard !values.isEmpty else { return nil }
        return round((values.reduce(0, +) / Double(values.count)) * 10) / 10
    }

    private func extractClientHealth(from payload: Any?, matching keyword: String) -> Double? {
        let values = collectCandidateObjects(from: payload, preferRecords: true) { dict in
            scoreCategoryValue(in: dict).lowercased().contains(keyword)
        }
        .compactMap { firstNumber(in: $0, keys: ["scoreValue", "score", "health", "healthScore", "percentage"]) }
        .filter { $0 >= 0 && $0 <= 100 }

        guard !values.isEmpty else { return nil }
        return round((values.reduce(0, +) / Double(values.count)) * 10) / 10
    }

    private func collectCandidateObjects(
        from payload: Any?,
        preferRecords: Bool = false,
        predicate: (JSONDictionary) -> Bool
    ) -> [JSONDictionary] {
        guard let payload else { return [] }
        if preferRecords, let records = extractRecords(from: payload) {
            return records.filter(predicate)
        }
        var objects: [JSONDictionary] = []

        func walk(_ node: Any) {
            if let dict = node as? JSONDictionary {
                if predicate(dict) {
                    objects.append(dict)
                }
                for value in dict.values {
                    walk(value)
                }
            } else if let array = node as? [Any] {
                for item in array {
                    walk(item)
                }
            }
        }

        walk(payload)
        return objects
    }

    private func extractRawCatalystResponses(from payload: Any?) -> [JSONDictionary] {
        guard let root = payload as? JSONDictionary,
              let rawEntries = root["data"] as? JSONDictionary,
              let raw = rawEntries["raw"] as? [Any] else {
            return []
        }

        var items: [JSONDictionary] = []
        for entry in raw {
            guard
                let rawEntry = entry as? JSONDictionary,
                let payloadDict = rawEntry["payload"] as? JSONDictionary,
                let results = payloadDict["results"] as? [Any]
            else {
                continue
            }

            for result in results {
                guard
                    let resultDict = result as? JSONDictionary,
                    let data = resultDict["data"] as? JSONDictionary,
                    let response = data["response"] as? [Any]
                else {
                    continue
                }

                let clusterName = ((resultDict["cluster_info"] as? JSONDictionary)?["name"] as? String) ?? ""
                for item in response {
                    guard var dict = item as? JSONDictionary else { continue }
                    if !clusterName.isEmpty {
                        dict["clusterName"] = clusterName
                    }
                    items.append(dict)
                }
            }
        }
        return items
    }

    private func extractRecords(from payload: Any?) -> [JSONDictionary]? {
        guard
            let root = payload as? JSONDictionary,
            let data = root["data"] as? JSONDictionary,
            let records = data["records"] as? [Any]
        else {
            return nil
        }

        return records.compactMap { item in
            guard let record = item as? JSONDictionary else { return nil }
            var merged = record
            if let attributes = record["attributes"] as? JSONDictionary {
                for (key, value) in attributes {
                    merged[key] = value
                }
            }
            return merged
        }
    }

    private func hostnameForDevice(uuid: String?, from payload: Any?) -> String? {
        guard let uuid else { return nil }
        let devices = extractRawCatalystResponses(from: payload)
        return devices.first(where: {
            firstString(in: $0, keys: ["deviceUuid", "uuid", "id"]) == uuid
        }).flatMap { firstString(in: $0, keys: ["hostname", "deviceName", "name"]) }
    }

    private func firstString(in dict: JSONDictionary, keys: [String]) -> String? {
        for key in keys {
            if let value = dict[key] as? String {
                let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
                if !trimmed.isEmpty {
                    return trimmed
                }
            }
        }
        return nil
    }

    private func firstNumber(in dict: JSONDictionary, keys: [String]) -> Double? {
        for key in keys {
            if let value = dict[key] as? NSNumber {
                return value.doubleValue
            }
            if let value = dict[key] as? String, let parsed = Double(value) {
                return parsed
            }
        }
        return nil
    }

    private func boolValue(in dict: JSONDictionary, keys: [String]) -> Bool? {
        for key in keys {
            if let value = dict[key] as? Bool {
                return value
            }
            if let value = dict[key] as? String {
                switch value.lowercased() {
                case "true", "yes", "up", "healthy", "reachable", "connected":
                    return true
                case "false", "no", "down", "unhealthy", "unreachable", "disconnected":
                    return false
                default:
                    break
                }
            }
        }
        return nil
    }

    private func compactStrings(in dict: JSONDictionary, keys: [String]) -> [String] {
        var values: [String] = []
        for key in keys {
            if let string = dict[key] as? String, !string.isEmpty {
                values.append(string)
            } else if let list = dict[key] as? [String] {
                values.append(contentsOf: list.filter { !$0.isEmpty })
            } else if let list = dict[key] as? [Any] {
                values.append(contentsOf: list.compactMap { $0 as? String }.filter { !$0.isEmpty })
            }
        }
        return values
    }

    private func scoreCategoryValue(in dict: JSONDictionary) -> String {
        if let category = dict["scoreCategory"] as? JSONDictionary {
            return firstString(in: category, keys: ["value", "scoreCategory"]) ?? ""
        }
        return firstString(in: dict, keys: ["clientType", "type", "category"]) ?? ""
    }

    private func statusLabel(for score: Double?) -> String {
        guard let score else { return "neutral" }
        if score >= 80 { return "good" }
        if score >= 0 && score < 80 { return "bad" }
        return "neutral"
    }

    private func formatTimeWindow(from dict: JSONDictionary) -> String? {
        if let end = int64Value(firstNumber(in: dict, keys: ["endtime"])),
           let start = int64Value(firstNumber(in: dict, keys: ["starttime"])) {
            return "\(formatEpoch(start)) - \(formatEpoch(end))"
        }
        return formatTimestamp(from: dict)
    }

    private func formatTimestamp(from dict: JSONDictionary) -> String? {
        if let millis = int64Value(firstNumber(in: dict, keys: ["last_occurence_time", "timestamp", "updatedAt", "time"])) {
            return formatEpoch(millis)
        }
        return firstString(in: dict, keys: ["timestamp", "lastOccurred", "updatedAt", "time"])
    }

    private func metricValueText(_ value: Any) -> String {
        if let intValue = intValue(value) {
            return "\(intValue)"
        }
        if let stringValue = value as? String {
            return stringValue
        }
        return String(describing: value)
    }

    private func prettifyMetricKey(_ key: String) -> String {
        key
            .replacingOccurrences(of: "_", with: " ")
            .split(separator: " ")
            .map { $0.capitalized }
            .joined(separator: " ")
    }

    private func percentageText(_ value: Double?) -> String {
        guard let value else { return "-- %" }
        return "\(Int(value))%"
    }

    private func intValue(_ value: Any?) -> Int? {
        if let value = value as? Int { return value }
        if let value = value as? Double { return Int(value) }
        if let value = value as? NSNumber { return value.intValue }
        if let value = value as? String, let parsed = Int(value) { return parsed }
        return nil
    }

    private func int64Value(_ value: Any?) -> Int64? {
        if let value = value as? Int64 { return value }
        if let value = value as? Int { return Int64(value) }
        if let value = value as? Double { return Int64(value) }
        if let value = value as? NSNumber { return value.int64Value }
        if let value = value as? String, let parsed = Int64(value) { return parsed }
        return nil
    }

    private func priorityBucket(_ raw: String) -> String {
        let value = raw.lowercased()
        if value.contains("p1") || value.contains("critical") {
            return "P1"
        }
        if value.contains("p2") || value.contains("high") {
            return "P2"
        }
        if value.contains("p3") || value.contains("medium") {
            return "P3"
        }
        return "P4"
    }

    private func deviceCategoryKey(for category: String) -> String {
        switch category.lowercased() {
        case "wireless-lan-controllers": return "wireless_lan_controllers"
        case "access-points": return "access_points"
        case "switches": return "switches"
        case "routers": return "routers"
        default: return "other"
        }
    }

    private func deviceCategory(for device: ManagedDevice) -> String {
        let text = [device.hostname, device.platform, device.version].joined(separator: " ").lowercased()
        if text.contains("wlc") || text.contains("controller") {
            return "wireless_lan_controllers"
        }
        if text.contains("wireless") || text.contains("access point") || text.contains("aironet") || text.contains("catalyst 91") {
            return "access_points"
        }
        if text.contains("router") || text.contains("isr") || text.contains("asr") {
            return "routers"
        }
        if text.contains("switch") || text.contains("catalyst 9") || text.contains("9300") || text.contains("9400") || text.contains("9500") || text.contains("2960") {
            return "switches"
        }
        return "other"
    }
}

private extension Array where Element == String {
    func ifEmpty(_ fallback: [String]) -> [String] {
        isEmpty ? fallback : self
    }
}

private struct LoadProgressState {
    var completed: Int = 0
    var total: Int = 0
    var lastUpdated: Date? = nil

    var isVisible: Bool {
        total > 0
    }

    var fractionCompleted: Double {
        guard total > 0 else { return 0 }
        return min(max(Double(completed) / Double(total), 0), 1)
    }

    var statusText: String {
        isComplete ? "Loading complete" : "Loading"
    }

    var tintColor: Color {
        isComplete ? Color(red: 0.25, green: 0.61, blue: 0.12) : Color(red: 0.17, green: 0.46, blue: 0.87)
    }

    var isComplete: Bool {
        total > 0 && completed >= total
    }
}

private struct LoadProgressHeader: View {
    let progress: LoadProgressState

    var body: some View {
        if progress.isVisible {
            VStack(alignment: .leading, spacing: 10) {
                Text(progress.statusText)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.9)

                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.gray.opacity(0.18))
                        Capsule()
                            .fill(progress.tintColor)
                            .frame(width: max(geometry.size.width * progress.fractionCompleted, progress.fractionCompleted > 0 ? 18 : 0))
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 12)
                .animation(.easeInOut(duration: 0.2), value: progress.fractionCompleted)

                Text(progress.lastUpdated.map(progressTimestamp) ?? "Waiting for data...")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(Color(.systemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(Color.gray.opacity(0.18), lineWidth: 1)
            )
        }
    }

    private func progressTimestamp(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d, yyyy, h:mm a"
        return formatter.string(from: date)
    }
}

private enum AppRoute: Hashable {
    case cluster(ClusterCard)
    case merakiOrganization(MerakiOrganization)
}

private enum HomePlatformFilter: Equatable {
    case all
    case catalystCenters
    case meraki
}

private enum HomeDashboardCard: Identifiable {
    case cluster(ClusterCard)
    case meraki(MerakiOrganization)

    var id: String {
        switch self {
        case .cluster(let card):
            return "cluster-\(card.id)"
        case .meraki(let organization):
            return "meraki-\(organization.id)"
        }
    }
}

struct ContentView: View {
    @State private var navigationPath: [AppRoute] = []
    @State private var cards: [ClusterCard] = []
    @State private var merakiOrganizations: [MerakiOrganization] = []
    @State private var generatedAt = ""
    @State private var loading = false
    @State private var errorMessage: String?
    @State private var showFeedbackSheet = false
    @State private var loadProgress = LoadProgressState()
    @State private var showPlatformMenu = false
    @State private var menuSearchText = ""
    @State private var homeFilter: HomePlatformFilter = .all

    var body: some View {
        NavigationStack(path: $navigationPath) {
            ZStack(alignment: .leading) {
                VStack(spacing: 0) {
                    CatalystTopBanner {
                        withAnimation(.easeInOut(duration: 0.25)) {
                            showPlatformMenu = true
                        }
                    }

                    ScrollView {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(spacing: 10) {
                                Text("Global Overview")
                                    .font(.largeTitle)
                                    .fontWeight(.bold)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.8)

                                Text("New")
                                    .font(.headline)
                                    .fontWeight(.semibold)
                                    .foregroundColor(.white.opacity(0.95))
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 7)
                                    .background(
                                        Capsule()
                                            .fill(Color(red: 0.39, green: 0.40, blue: 0.61))
                                    )
                            }
                            .frame(maxWidth: .infinity, alignment: .center)
                            .padding(.horizontal)
                            .padding(.top, 6)

                            LoadProgressHeader(progress: loadProgress)
                                .padding(.horizontal)

                            HomeDashboardFilterBar(
                                selectedFilter: $homeFilter,
                                catalystCount: cards.count,
                                merakiCount: merakiOrganizations.count
                            )
                            .padding(.horizontal)

                            if let errorMessage, cards.isEmpty {
                                VStack(spacing: 12) {
                                    Text("Failed to load")
                                        .font(.headline)
                                    Text(errorMessage)
                                        .font(.caption)
                                        .multilineTextAlignment(.center)
                                        .foregroundColor(.secondary)
                                    Button("Retry") {
                                        Task { await load() }
                                    }
                                }
                                .padding()
                                .frame(maxWidth: .infinity)
                            }

                            LazyVGrid(
                                columns: [
                                    GridItem(.flexible(), alignment: .top),
                                    GridItem(.flexible(), alignment: .top),
                                ],
                                spacing: 10
                            ) {
                                if cards.isEmpty && loading {
                                    ForEach(0..<4, id: \.self) { _ in
                                        ClusterWidgetPlaceholder()
                                    }
                                } else {
                                    ForEach(displayedHomeCards) { item in
                                        NavigationLink(value: route(for: item)) {
                                            HomeDashboardGridCard(item: item)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                            .padding(.horizontal)
                        }
                        .padding(.bottom, 12)
                    }
                    .refreshable {
                        await load()
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)

                    MakeAWishFooter {
                        showFeedbackSheet = true
                    }
                        .padding(.horizontal, 16)
                        .padding(.top, 8)
                        .padding(.bottom, 10)
                        .background(Color(.systemBackground))
                }

                if showPlatformMenu {
                    Color.black.opacity(0.28)
                        .ignoresSafeArea()
                        .onTapGesture {
                            withAnimation(.easeInOut(duration: 0.25)) {
                                showPlatformMenu = false
                            }
                        }
                }

                if showPlatformMenu {
                    PlatformDrawerView(
                        clusters: filteredClusters,
                        merakiOrganizations: filteredMerakiOrganizations,
                        searchText: $menuSearchText,
                        onSelectGlobalOverview: {
                            withAnimation(.easeInOut(duration: 0.25)) {
                                showPlatformMenu = false
                            }
                            navigationPath = []
                        },
                        onSelectCluster: { cluster in
                            withAnimation(.easeInOut(duration: 0.25)) {
                                showPlatformMenu = false
                            }
                            navigationPath.append(.cluster(cluster))
                        },
                        onSelectMerakiOrganization: { organization in
                            withAnimation(.easeInOut(duration: 0.25)) {
                                showPlatformMenu = false
                            }
                            navigationPath.append(.merakiOrganization(organization))
                        }
                    )
                    .frame(width: 340)
                    .transition(.move(edge: .leading))
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showFeedbackSheet) {
                FeedbackSheetView()
            }
            .navigationDestination(for: AppRoute.self) { route in
                switch route {
                case .cluster(let cluster):
                    ClusterDetailView(cluster: cluster)
                case .merakiOrganization(let organization):
                    MerakiOrganizationDetailView(organization: organization)
                }
            }
            .task {
                await load()
            }
        }
    }

    private func load() async {
        loading = true
        errorMessage = nil
        loadProgress = LoadProgressState(completed: 0, total: 1, lastUpdated: nil)
        do {
            let response = try await APIClient.shared.fetchDashboard()
            cards = response.clusters
            merakiOrganizations = response.merakiOrganizations
            generatedAt = response.generatedAt
            loadProgress = LoadProgressState(
                completed: 1,
                total: max(response.clusters.count + 1, 1),
                lastUpdated: parsedProgressDate(from: response.generatedAt) ?? Date()
            )
            loading = response.clusters.isEmpty

            await withTaskGroup(of: ClusterCard?.self) { group in
                for card in response.clusters {
                    group.addTask {
                        try? await APIClient.shared.fetchDashboardCardDetails(for: card)
                    }
                }

                for await updatedCard in group {
                    guard let updatedCard else { continue }
                    if let index = cards.firstIndex(where: { $0.id == updatedCard.id }) {
                        cards[index] = updatedCard
                    }
                    loadProgress.completed += 1
                    loadProgress.lastUpdated = Date()
                }
            }
            loadProgress.completed = loadProgress.total
            loadProgress.lastUpdated = Date()
            loading = false
        } catch {
            loading = false
            let endpoint = AppConfig.baseURL.absoluteString
            if let urlError = error as? URLError {
                errorMessage = "Could not connect to \(endpoint). URLError: \(urlError.code.rawValue). " +
                "Verify the gateway is reachable and, if required, set CATALYST_API_KEY in the app scheme."
            } else {
                errorMessage = "Could not connect to \(endpoint). \(error.localizedDescription)"
            }
            loadProgress.lastUpdated = Date()
        }
    }

    private func parsedProgressDate(from rawValue: String) -> Date? {
        ISO8601DateFormatter().date(from: rawValue)
    }

    private var filteredClusters: [ClusterCard] {
        if menuSearchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return cards
        }
        let query = menuSearchText.lowercased()
        return cards.filter {
            $0.name.lowercased().contains(query) ||
            ($0.host?.lowercased().contains(query) ?? false)
        }
    }

    private var filteredMerakiOrganizations: [MerakiOrganization] {
        if menuSearchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return merakiOrganizations
        }
        let query = menuSearchText.lowercased()
        return merakiOrganizations.filter {
            $0.name.lowercased().contains(query) ||
            ($0.description?.lowercased().contains(query) ?? false)
        }
    }

    private var displayedHomeCards: [HomeDashboardCard] {
        switch homeFilter {
        case .all:
            return cards.map(HomeDashboardCard.cluster) + merakiOrganizations.map(HomeDashboardCard.meraki)
        case .catalystCenters:
            return cards.map(HomeDashboardCard.cluster)
        case .meraki:
            return merakiOrganizations.map(HomeDashboardCard.meraki)
        }
    }

    private func route(for item: HomeDashboardCard) -> AppRoute {
        switch item {
        case .cluster(let card):
            return .cluster(card)
        case .meraki(let organization):
            return .merakiOrganization(organization)
        }
    }
}

private enum FeedbackIntent: String, CaseIterable {
    case product = "Give product feedback"
    case issue = "Report an issue"
}

private struct FeedbackSheetView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var intent: FeedbackIntent = .product
    @State private var feedbackText = ""
    @State private var rating = 0
    @State private var name = "Prabhjit Bagga"
    @State private var email = "pbagga@cisco.com"
    @State private var mayContact = true

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        Text("We'd love to hear from you. Your feedback is helping to continually improve the Cisco Catalyst Center experience.")
                            .font(.body)
                            .foregroundColor(.secondary)

                        VStack(alignment: .leading, spacing: 10) {
                            Text("What would you like to do?")
                                .font(.title3)
                            HStack(spacing: 20) {
                                radioOption(.product)
                                radioOption(.issue)
                            }
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            Text("Tell us your feedback")
                                .font(.headline)
                            TextEditor(text: $feedbackText)
                                .frame(height: 110)
                                .padding(6)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8)
                                        .stroke(Color.gray.opacity(0.55), lineWidth: 1)
                                )
                        }

                        VStack(alignment: .leading, spacing: 10) {
                            Text("Rate your experience")
                                .font(.title3)
                                .foregroundColor(.secondary)
                            HStack(spacing: 18) {
                                ForEach(1...5, id: \.self) { value in
                                    Button {
                                        rating = value
                                    } label: {
                                        Image(systemName: value <= rating ? "face.smiling.fill" : "face.smiling")
                                            .font(.title2)
                                            .foregroundColor(value <= rating ? .blue : .secondary)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }

                        VStack(alignment: .leading, spacing: 12) {
                            Text("Name")
                                .font(.headline)
                            TextField("", text: $name)
                                .padding(12)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8)
                                        .stroke(Color.gray.opacity(0.55), lineWidth: 1)
                                )

                            Text("Email")
                                .font(.headline)
                            TextField("", text: $email)
                                .textInputAutocapitalization(.never)
                                .keyboardType(.emailAddress)
                                .padding(12)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8)
                                        .stroke(Color.gray.opacity(0.55), lineWidth: 1)
                                )
                        }

                        Toggle(isOn: $mayContact) {
                            Text("Cisco may contact me about my feedback")
                                .font(.title3)
                        }
                        .toggleStyle(.checkboxLike)
                    }
                    .padding(20)
                }

                Divider()
                HStack {
                    Button("Cancel") { dismiss() }
                        .foregroundColor(.blue)
                    Spacer()
                    Button("Send") {
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 10)
                    .background(feedbackText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? Color.blue.opacity(0.35) : Color.blue)
                    .foregroundColor(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
                    .disabled(feedbackText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 14)
            }
            .navigationTitle("Send Feedback")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .foregroundColor(.secondary)
                    }
                }
            }
        }
    }

    private func radioOption(_ option: FeedbackIntent) -> some View {
        Button {
            intent = option
        } label: {
            HStack(spacing: 10) {
                Image(systemName: intent == option ? "largecircle.fill.circle" : "circle")
                    .foregroundColor(.blue)
                    .font(.title2)
                Text(option.rawValue)
                    .font(.title3)
                    .foregroundColor(.primary)
            }
        }
        .buttonStyle(.plain)
    }
}

private struct CheckboxToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button {
            configuration.isOn.toggle()
        } label: {
            HStack(spacing: 12) {
                Image(systemName: configuration.isOn ? "checkmark.square.fill" : "square")
                    .font(.title2)
                    .foregroundColor(.blue)
                configuration.label
                Spacer()
            }
        }
        .buttonStyle(.plain)
    }
}

private extension ToggleStyle where Self == CheckboxToggleStyle {
    static var checkboxLike: CheckboxToggleStyle { .init() }
}

private struct CatalystTopBanner: View {
    let onMenuTap: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button(action: onMenuTap) {
                Image(systemName: "line.3.horizontal")
                    .font(.title2)
                    .foregroundColor(.white.opacity(0.95))
                    .frame(width: 38, height: 38)
                    .background(Color.white.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            .buttonStyle(.plain)

            Image("cisco meraki")
                .resizable()
                .scaledToFit()
                .frame(height: 38)

            Spacer()

            Label("Prabhjit", systemImage: "chevron.down")
                .labelStyle(.titleAndIcon)
                .font(.headline)
                .foregroundColor(.white.opacity(0.95))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            LinearGradient(
                colors: [
                    Color(red: 0.07, green: 0.22, blue: 0.41),
                    Color(red: 0.02, green: 0.12, blue: 0.28),
                ],
                startPoint: .leading,
                endPoint: .trailing
            )
        )
        .overlay(alignment: .top) {
            Rectangle()
                .fill(Color(red: 0.12, green: 0.46, blue: 0.95))
                .frame(height: 2)
        }
    }
}

private struct PlatformDrawerView: View {
    let clusters: [ClusterCard]
    let merakiOrganizations: [MerakiOrganization]
    @Binding var searchText: String
    let onSelectGlobalOverview: () -> Void
    let onSelectCluster: (ClusterCard) -> Void
    let onSelectMerakiOrganization: (MerakiOrganization) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(alignment: .leading, spacing: 14) {
                GlobalOverviewDrawerRow(action: onSelectGlobalOverview)

                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.secondary)
                    TextField("Search centers and organizations", text: $searchText)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
                .padding(12)
                .background(Color(.secondarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 14))
            }
            .padding(20)
            .background(Color(.systemBackground))

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    DrawerPlatformSection(
                        title: "Catalyst Centers",
                        subtitle: "\(clusters.count) available",
                        itemCount: clusters.count,
                        emptyState: "No Catalyst Centers match your search."
                    ) {
                        ForEach(clusters) { cluster in
                            DrawerClusterRow(cluster: cluster) {
                                onSelectCluster(cluster)
                            }
                        }
                    }

                    DrawerPlatformSection(
                        title: "Meraki Organizations",
                        subtitle: "\(merakiOrganizations.count) available",
                        itemCount: merakiOrganizations.count,
                        emptyState: "No Meraki organizations match your search."
                    ) {
                        ForEach(merakiOrganizations) { organization in
                            DrawerMerakiRow(organization: organization) {
                                onSelectMerakiOrganization(organization)
                            }
                        }
                    }
                }
                .padding(20)
            }

            MakeAWishFooter { }
                .allowsHitTesting(false)
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 20)
                .background(Color(.systemBackground))
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Color(.systemBackground))
        .ignoresSafeArea()
        .shadow(color: .black.opacity(0.18), radius: 24, x: 8, y: 0)
    }
}

private struct GlobalOverviewDrawerRow: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 18) {
                Image(systemName: "circle.grid.2x2.fill")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundColor(Color(red: 0.10, green: 0.61, blue: 0.79))
                    .frame(width: 30)

                Text("Global Overview")
                    .font(.title3)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)

                Spacer()
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.systemBackground))
            .overlay(alignment: .leading) {
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color(red: 0.10, green: 0.61, blue: 0.79))
                    .frame(width: 6)
                    .padding(.vertical, 10)
            }
            .clipShape(RoundedRectangle(cornerRadius: 20))
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(Color(.systemGray5), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

private struct DrawerPlatformSection<Content: View>: View {
    let title: String
    let subtitle: String
    let itemCount: Int
    let emptyState: String
    let content: Content

    init(
        title: String,
        subtitle: String,
        itemCount: Int,
        emptyState: String,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.subtitle = subtitle
        self.itemCount = itemCount
        self.emptyState = emptyState
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline)
                Text(subtitle)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            if itemCount == 0 {
                Text(emptyState)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.secondarySystemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 16))
            } else {
                VStack(spacing: 10) {
                    content
                }
            }
        }
    }
}

private struct DrawerClusterRow: View {
    let cluster: ClusterCard
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                Image(systemName: "server.rack")
                    .font(.title3)
                    .foregroundColor(.blue)
                    .frame(width: 24)

                VStack(alignment: .leading, spacing: 4) {
                    Text(cluster.name)
                        .font(.headline)
                        .foregroundColor(.primary)
                    Text(cluster.host ?? "Unknown host")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding(14)
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }
}

private struct DrawerMerakiRow: View {
    let organization: MerakiOrganization
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                Image(systemName: "building.2")
                    .font(.title3)
                    .foregroundColor(.teal)
                    .frame(width: 24)

                VStack(alignment: .leading, spacing: 4) {
                    Text(organization.name)
                        .font(.headline)
                        .foregroundColor(.primary)
                    Text(organization.description ?? "Meraki organization")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                }

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .padding(14)
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
    }
}

private struct MakeAWishFooter: View {
    let onTap: () -> Void

    var body: some View {
        Button {
            onTap()
        } label: {
            HStack {
                Spacer()
                Text("Make a wish ✨")
                    .font(.title3)
                    .fontWeight(.medium)
                    .foregroundColor(Color(red: 0.13, green: 0.44, blue: 0.86))
                Spacer()
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 14)
            .background(Color(.systemBackground))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(Color(red: 0.13, green: 0.44, blue: 0.86).opacity(0.35), lineWidth: 1)
            )
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
    }
}

private struct ClusterWidgetCard: View {
    let card: ClusterCard

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(card.name)
                .font(.headline)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
                .frame(height: 58, alignment: .topLeading)
            Text(card.host ?? "Unknown host")
                .font(.caption)
                .foregroundColor(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            HStack {
                MetricCell(label: "Version", value: card.clusterVersion ?? "Unknown")
                MetricCell(label: "Cluster Type", value: card.clusterType ?? "Single-node cluster")
            }
            HStack {
                MetricCell(label: "Status", value: card.healthy ? "Healthy" : "Unhealthy", valueColor: card.healthy ? .green : .red)
                MetricCell(label: "Services Health", value: formatPercent(card.servicesHealthPercent))
            }
            Text("Sites: \(metricText(card.siteCount)) • Devices: \(metricText(card.deviceCount))")
                .font(.caption)
                .foregroundColor(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(minHeight: 206, alignment: .topLeading)
        .padding(10)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func formatPercent(_ value: Double?) -> String {
        guard let value else { return "-- %" }
        return "\(Int(value))%"
    }

    private func metricText(_ value: Int?) -> String {
        guard let value else { return "--" }
        return "\(value)"
    }
}

private struct HomeDashboardGridCard: View {
    let item: HomeDashboardCard

    var body: some View {
        switch item {
        case .cluster(let card):
            ClusterWidgetCard(card: card)
        case .meraki(let organization):
            MerakiOrganizationCard(organization: organization)
        }
    }
}

private struct MerakiOrganizationCard: View {
    let organization: MerakiOrganization

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(organization.name)
                .font(.headline)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
                .frame(height: 58, alignment: .topLeading)

            Text(organization.description ?? "Meraki organization")
                .font(.caption)
                .foregroundColor(.secondary)
                .lineLimit(2)
                .minimumScaleFactor(0.8)

            HStack {
                MetricCell(label: "Platform", value: "Meraki")
                MetricCell(label: "Access", value: organization.enabled ? "Enabled" : "Disabled")
            }

            HStack {
                MetricCell(label: "Status", value: organization.enabled ? "Healthy" : "Disabled", valueColor: organization.enabled ? .green : .orange)
                MetricCell(label: "Type", value: "Organization")
            }

            Text("Meraki cloud organization")
                .font(.caption)
                .foregroundColor(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(minHeight: 206, alignment: .topLeading)
        .padding(10)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

private struct MetricCell: View {
    let label: String
    let value: String
    var valueColor: Color = .primary

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(label)
                .font(.caption2)
                .foregroundColor(.secondary)
            Text(value)
                .font(.caption)
                .foregroundColor(valueColor)
                .fontWeight(.medium)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(height: 34, alignment: .topLeading)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct ClusterDetailView: View {
    let cluster: ClusterCard

    var body: some View {
        ClusterTabbedDetailView(cluster: cluster)
        .navigationTitle(cluster.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct MerakiOrganizationDetailView: View {
    let organization: MerakiOrganization

    var body: some View {
        List {
            Section("Organization") {
                DetailRow(label: "Name", value: organization.name)
                DetailRow(label: "Description", value: organization.description ?? "Not provided")
                DetailRow(label: "Status", value: organization.enabled ? "Enabled" : "Disabled")
            }

            Section("Notes") {
                Text("Meraki organization discovery is now available from the gateway. Additional Meraki drill-in data can be added here as more endpoints are connected.")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .padding(.vertical, 4)
            }
        }
        .navigationTitle(organization.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct HomeDashboardFilterBar: View {
    @Binding var selectedFilter: HomePlatformFilter
    let catalystCount: Int
    let merakiCount: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                HomeFilterDashlet(
                    title: "Catalyst Centers",
                    countText: "\(catalystCount)",
                    tint: Color(red: 0.12, green: 0.46, blue: 0.95),
                    isSelected: selectedFilter == .catalystCenters
                ) {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
                        selectedFilter = selectedFilter == .catalystCenters ? .all : .catalystCenters
                    }
                }

                HomeFilterDashlet(
                    title: "Meraki",
                    countText: "\(merakiCount)",
                    tint: Color(red: 0.25, green: 0.61, blue: 0.12),
                    isSelected: selectedFilter == .meraki
                ) {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
                        selectedFilter = selectedFilter == .meraki ? .all : .meraki
                    }
                }
            }

            if selectedFilter != .all {
                Button("Reset filter") {
                    withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
                        selectedFilter = .all
                    }
                }
                .font(.subheadline)
                .fontWeight(.semibold)
                .foregroundColor(.blue)
            }
        }
    }
}

private struct HomeFilterDashlet: View {
    let title: String
    let countText: String
    let tint: Color
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(countText)
                        .font(.title3)
                        .fontWeight(.bold)
                        .foregroundColor(.primary)
                    Spacer(minLength: 8)
                    Circle()
                        .fill(tint.opacity(isSelected ? 1 : 0.22))
                        .frame(width: 10, height: 10)
                }

                Text(title)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity, minHeight: 42, alignment: .leading)
            .padding(.horizontal, 14)
            .padding(.vertical, 7)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(isSelected ? tint.opacity(0.08) : Color(.systemBackground))
            )
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(tint.opacity(isSelected ? 1 : 0.55), lineWidth: isSelected ? 2.5 : 1.5)
            )
            .shadow(color: tint.opacity(isSelected ? 0.16 : 0.05), radius: isSelected ? 12 : 6, x: 0, y: isSelected ? 6 : 3)
            .scaleEffect(isSelected ? 1.015 : 1.0)
            .animation(.spring(response: 0.28, dampingFraction: 0.78), value: isSelected)
        }
        .buttonStyle(.plain)
    }
}

private enum ClusterTab: Hashable {
    case home
    case devices
    case clients
    case alerts
    case settings
}

private struct ClusterTabbedDetailView: View {
    let cluster: ClusterCard
    @State private var selectedTab: ClusterTab = .home

    var body: some View {
        TabView(selection: $selectedTab) {
            ClusterHomeTabView(cluster: cluster)
                .tabItem {
                    Image(systemName: "house")
                    Text("Home")
                }
                .tag(ClusterTab.home)

            ClusterDevicesTabView(cluster: cluster)
                .tabItem {
                    Image(systemName: "desktopcomputer")
                    Text("Devices")
                }
                .tag(ClusterTab.devices)

            ClusterClientsTabView(cluster: cluster)
                .tabItem {
                    Image(systemName: "laptopcomputer")
                    Text("Clients")
                }
                .tag(ClusterTab.clients)

            ClusterAlertsTabView(cluster: cluster)
                .tabItem {
                    Image(systemName: "bell")
                    Text("Alerts")
                }
                .tag(ClusterTab.alerts)

            ClusterSettingsTabView(cluster: cluster)
                .tabItem {
                    Image(systemName: "gearshape")
                    Text("Settings")
                }
                .tag(ClusterTab.settings)
        }
    }
}

private struct ClusterHomeTabView: View {
    let cluster: ClusterCard
    @State private var summary: ClusterSummaryResponse?
    @State private var loading = false
    @State private var errorMessage: String?
    @State private var loadProgress = LoadProgressState()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                LoadProgressHeader(progress: loadProgress)

                if !loading, summary != nil {
                    AIInsightsPanel(scope: .catalystCenter, clusterName: cluster.name)
                }

                if let errorMessage {
                    InlineErrorCard(title: "Failed to load cluster", message: errorMessage)
                }

                NavigationLink {
                    IssuesListView(clusterName: cluster.name)
                } label: {
                    GroupBox {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Text("Issues")
                                    .font(.headline)
                                Spacer()
                                Text("Tap for details")
                                    .font(.caption)
                                    .foregroundColor(.blue)
                            }
                            HStack(spacing: 10) {
                                PriorityCard(title: "P1", value: summary?.issueCounts?.p1, color: .red)
                                PriorityCard(title: "P2", value: summary?.issueCounts?.p2, color: .orange)
                                PriorityCard(title: "P3", value: summary?.issueCounts?.p3, color: .yellow)
                                PriorityCard(title: "P4", value: summary?.issueCounts?.p4, color: .blue)
                            }
                        }
                    }
                }
                .buttonStyle(.plain)

                HStack(spacing: 12) {
                    NavigationLink {
                        NonComplianceListView(clusterName: cluster.name)
                    } label: {
                        SummaryCountCard(
                            title: "Non-Compliance Devices",
                            value: summary?.nonComplianceCount,
                            subtitle: "Tap to see why non-compliant",
                            tint: .orange
                        )
                    }
                    .buttonStyle(.plain)

                    NavigationLink {
                        VulnerabilitiesListView(clusterName: cluster.name)
                    } label: {
                        SummaryCountCard(
                            title: "Vulnerabilities",
                            value: summary?.vulnerabilityCount,
                            subtitle: "Tap to view current PSIRT issues",
                            tint: .red
                        )
                    }
                    .buttonStyle(.plain)
                }

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    NavigationLink {
                        DeviceInventoryListView(clusterName: cluster.name, title: "Wireless LAN Controllers", category: "wireless-lan-controllers")
                    } label: {
                        DetailTile(title: "Wireless LAN Controller", value: summary?.deviceBreakdown?.wirelessLanControllers, icon: "antenna.radiowaves.left.and.right")
                    }
                    .buttonStyle(.plain)

                    NavigationLink {
                        DeviceInventoryListView(clusterName: cluster.name, title: "Switches", category: "switches")
                    } label: {
                        DetailTile(title: "Switches", value: summary?.deviceBreakdown?.switches, icon: "server.rack")
                    }
                    .buttonStyle(.plain)
                    NavigationLink {
                        DeviceInventoryListView(clusterName: cluster.name, title: "Access Points", category: "access-points")
                    } label: {
                        DetailTile(title: "Access Points", value: summary?.deviceBreakdown?.accessPoints, icon: "wifi")
                    }
                    .buttonStyle(.plain)

                    NavigationLink {
                        DeviceInventoryListView(clusterName: cluster.name, title: "Routers", category: "routers")
                    } label: {
                        DetailTile(title: "Routers", value: summary?.deviceBreakdown?.routers, icon: "point.topleft.down.curvedto.point.bottomright.up")
                    }
                    .buttonStyle(.plain)
                }

                if let networkSummary = summary?.networkSummary {
                    GroupBox {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text("Service Health")
                                    .font(.headline)
                                Spacer()
                                Text(networkSummary.timeRange)
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                            }
                            HStack(spacing: 10) {
                                AssuranceMetric(title: "Overall Health", value: networkSummary.uptimePercent)
                                AssuranceMetric(title: "Sites", value: summary?.siteCount.flatMap(Double.init))
                            }
                        }
                    }
                } else if loading {
                    PlaceholderGroupBox(title: "Service Health", rows: 1)
                }

                NavigationLink {
                    AssuranceDetailView(clusterName: cluster.name)
                } label: {
                    GroupBox {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text("Assurance Summary")
                                    .font(.headline)
                                Spacer()
                                Text(summary?.assuranceSummary?.timeRange ?? "Loading...")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                            }
                            HStack(spacing: 10) {
                                AssuranceMetric(title: "Network Devices", value: summary?.assuranceSummary?.deviceHealthPercent)
                                AssuranceMetric(title: "Wireless Clients", value: summary?.assuranceSummary?.wirelessClientHealthPercent)
                                AssuranceMetric(title: "Wired Clients", value: summary?.assuranceSummary?.wiredClientHealthPercent)
                            }
                            HStack {
                                Spacer()
                                Text("View Details")
                                    .font(.footnote)
                                    .foregroundColor(.blue)
                            }
                        }
                    }
                }
                .buttonStyle(.plain)
            }
            .padding()
        }
        .overlay {
            if loading && summary == nil {
                EmptyView()
            }
        }
        .task {
            await load()
        }
    }

    private func load() async {
        loading = true
        errorMessage = nil
        summary = APIClient.shared.makeEmptyClusterSummary(clusterName: cluster.name)
        loadProgress = LoadProgressState(completed: 0, total: 4, lastUpdated: nil)
        await withTaskGroup(of: Void.self) { group in
            group.addTask {
                do {
                    let overview = try await APIClient.shared.fetchOverviewSection(clusterName: cluster.name)
                    await MainActor.run {
                        mergeSummary(overview)
                        markProgressStepComplete()
                    }
                } catch {
                    await MainActor.run {
                        self.errorMessage = error.localizedDescription
                        markProgressStepComplete()
                    }
                }
            }

            group.addTask {
                do {
                    let issues = try await APIClient.shared.fetchIssues(clusterName: cluster.name)
                    await MainActor.run {
                        mergeSummary(
                            ClusterSummaryResponse(
                                cluster: cluster.name,
                                siteCount: nil,
                                deviceCount: nil,
                                deviceBreakdown: nil,
                                networkSummary: nil,
                                nonComplianceCount: nil,
                                vulnerabilityCount: nil,
                                issueCounts: issues.counts,
                                assuranceSummary: nil
                            )
                        )
                        markProgressStepComplete()
                    }
                } catch {
                    await MainActor.run {
                        markProgressStepComplete()
                    }
                }
            }

            group.addTask {
                do {
                    async let nonCompliance = APIClient.shared.fetchNonCompliance(clusterName: cluster.name)
                    async let vulnerabilities = APIClient.shared.fetchVulnerabilities(clusterName: cluster.name)
                    let nonComplianceResponse = try await nonCompliance
                    let vulnerabilityResponse = try await vulnerabilities
                    await MainActor.run {
                        mergeSummary(
                            ClusterSummaryResponse(
                                cluster: cluster.name,
                                siteCount: nil,
                                deviceCount: nil,
                                deviceBreakdown: nil,
                                networkSummary: nil,
                                nonComplianceCount: nonComplianceResponse.count,
                                vulnerabilityCount: vulnerabilityResponse.count,
                                issueCounts: nil,
                                assuranceSummary: nil
                            )
                        )
                        markProgressStepComplete()
                    }
                } catch {
                    await MainActor.run {
                        markProgressStepComplete()
                    }
                }
            }

            group.addTask {
                do {
                    let assurance = try await APIClient.shared.fetchAssuranceSummary(clusterName: cluster.name)
                    await MainActor.run {
                        mergeSummary(
                            ClusterSummaryResponse(
                                cluster: cluster.name,
                                siteCount: nil,
                                deviceCount: nil,
                                deviceBreakdown: nil,
                                networkSummary: nil,
                                nonComplianceCount: nil,
                                vulnerabilityCount: nil,
                                issueCounts: nil,
                                assuranceSummary: assurance.assuranceSummary
                            )
                        )
                        markProgressStepComplete()
                    }
                } catch {
                    await MainActor.run {
                        markProgressStepComplete()
                    }
                }
            }
        }
        loadProgress.completed = loadProgress.total
        loadProgress.lastUpdated = Date()
        loading = false
    }

    private func mergeSummary(_ partial: ClusterSummaryResponse) {
        let current = summary ?? APIClient.shared.makeEmptyClusterSummary(clusterName: cluster.name)
        summary = ClusterSummaryResponse(
            cluster: cluster.name,
            siteCount: partial.siteCount ?? current.siteCount,
            deviceCount: partial.deviceCount ?? current.deviceCount,
            deviceBreakdown: partial.deviceBreakdown ?? current.deviceBreakdown,
            networkSummary: partial.networkSummary ?? current.networkSummary,
            nonComplianceCount: partial.nonComplianceCount ?? current.nonComplianceCount,
            vulnerabilityCount: partial.vulnerabilityCount ?? current.vulnerabilityCount,
            issueCounts: partial.issueCounts ?? current.issueCounts,
            assuranceSummary: partial.assuranceSummary ?? current.assuranceSummary
        )
    }

    private func markProgressStepComplete() {
        loadProgress.completed = min(loadProgress.completed + 1, loadProgress.total)
        loadProgress.lastUpdated = Date()
    }
}

private struct ClusterDevicesTabView: View {
    let cluster: ClusterCard
    @State private var inventories: [String: [ManagedDevice]] = [:]
    @State private var loading = false
    @State private var errorMessage: String?
    @State private var searchText = ""
    @State private var loadProgress = LoadProgressState()

    private let categories: [(title: String, key: String)] = [
        ("WIRELESS LAN CONTROLLERS", "wireless-lan-controllers"),
        ("ACCESS POINTS", "access-points"),
        ("SWITCHES", "switches"),
        ("ROUTERS", "routers"),
    ]

    var body: some View {
        ZStack {
            Color(.systemGroupedBackground)
                .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    LoadProgressHeader(progress: loadProgress)

                    if !loading, !inventories.isEmpty {
                        AIInsightsPanel(scope: .devices, clusterName: cluster.name)
                    }

                    if let errorMessage {
                        InlineErrorCard(title: "Device Data Delayed", message: errorMessage)
                    }

                    HStack(spacing: 10) {
                        HStack(spacing: 8) {
                            Image(systemName: "magnifyingglass")
                                .foregroundColor(.gray)
                            TextField("Search by name, serial, IP...", text: $searchText)
                                .foregroundColor(.primary)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                        }
                        .padding(10)
                        .background(Color(.secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 12))

                        Text("Filter")
                            .foregroundColor(.blue)
                            .font(.headline)
                    }
                    .padding(.bottom, 2)

                    ForEach(categories, id: \.key) { category in
                        let items = filteredItems(for: category.key)
                        if !items.isEmpty {
                            DeviceSectionCard(title: category.title, items: items)
                        } else if loading {
                            PlaceholderGroupBox(title: category.title, rows: 3)
                        }
                    }
                }
                .padding()
            }
        }
        .preferredColorScheme(.light)
        .task {
            await load()
        }
    }

    private func filteredItems(for key: String) -> [ManagedDevice] {
        let base = inventories[key] ?? []
        if searchText.isEmpty {
            return base
        }
        let q = searchText.lowercased()
        return base.filter {
            $0.hostname.lowercased().contains(q) ||
            $0.serial.lowercased().contains(q) ||
            $0.ip.lowercased().contains(q)
        }
    }

    private func load() async {
        loading = true
        errorMessage = nil
        inventories = [:]
        loadProgress = LoadProgressState(completed: 0, total: categories.count, lastUpdated: nil)
        await withTaskGroup(of: (String, [ManagedDevice])?.self) { group in
            for category in categories {
                group.addTask {
                    do {
                        let response = try await APIClient.shared.fetchDeviceInventory(
                            clusterName: cluster.name,
                            category: category.key
                        )
                        return (category.key, response.items)
                    } catch {
                        return nil
                    }
                }
            }

            for await result in group {
                if let (key, items) = result {
                    inventories[key] = items
                }
                loadProgress.completed = min(loadProgress.completed + 1, loadProgress.total)
                loadProgress.lastUpdated = Date()
            }
        }
        loadProgress.completed = loadProgress.total
        loadProgress.lastUpdated = Date()
        loading = false
        if inventories.isEmpty {
            errorMessage = "No device inventory data returned."
        }
    }
}

private struct ClusterClientsTabView: View {
    let cluster: ClusterCard
    @State private var clients: [ClientRow] = []
    @State private var loading = false
    @State private var searchText = ""
    @State private var errorMessage: String?

    var body: some View {
        ZStack {
            Color(.systemGroupedBackground)
                .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if !loading, !clients.isEmpty {
                        AIInsightsPanel(scope: .clients, clusterName: cluster.name)
                    }

                    if let errorMessage {
                        InlineErrorCard(title: "Client Data Delayed", message: errorMessage)
                    }

                    HStack(spacing: 10) {
                        HStack(spacing: 8) {
                            Image(systemName: "magnifyingglass")
                                .foregroundColor(.gray)
                            TextField("Search by name, MAC, IP, or...", text: $searchText)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                        }
                        .padding(10)
                        .background(Color(.secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 12))

                        Text("Filter")
                            .foregroundColor(.blue)
                            .font(.headline)
                    }

                    HStack {
                        Text("Filter by")
                            .font(.title3)
                        Spacer()
                        HStack(spacing: 4) {
                            Text("Past day")
                            Image(systemName: "clock")
                            Image(systemName: "chevron.right")
                                .foregroundColor(.gray)
                        }
                        .foregroundColor(.blue)
                        .font(.title3)
                    }
                    .padding()
                    .background(Color(.systemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16).stroke(Color.gray.opacity(0.25), lineWidth: 1)
                    )

                    Text(loading && clients.isEmpty ? "Loading results..." : "\(filteredClients.count) RESULTS")
                        .font(.title3)
                        .fontWeight(.bold)
                        .foregroundColor(Color(.label))

                    if filteredClients.isEmpty {
                        if loading {
                            PlaceholderListCard(rows: 3)
                        } else {
                            Text("No client records returned for this time range.")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                                .padding(.top, 8)
                        }
                    } else {
                        VStack(spacing: 0) {
                            ForEach(Array(filteredClients.enumerated()), id: \.element.id) { idx, client in
                                NavigationLink {
                                    ClientDetailView(client: client)
                                } label: {
                                    HStack(alignment: .top, spacing: 12) {
                                        Image(systemName: clientIcon(for: client))
                                            .foregroundColor(.gray)
                                            .font(.title3)
                                            .frame(width: 28, height: 28)
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text(client.name)
                                                .font(.title3)
                                                .foregroundColor(.primary)
                                            Text("Last check in \(client.lastCheck)")
                                                .font(.body)
                                                .foregroundColor(.secondary)
                                            Text(client.traffic)
                                                .font(.title3)
                                                .foregroundColor(.secondary)
                                        }
                                        Spacer()
                                        Image(systemName: "chevron.right")
                                            .foregroundColor(.gray)
                                            .padding(.top, 6)
                                    }
                                    .padding(.vertical, 14)
                                    .padding(.horizontal, 14)
                                }
                                .buttonStyle(.plain)

                                if idx < filteredClients.count - 1 {
                                    Divider().overlay(Color.gray.opacity(0.3))
                                        .padding(.leading, 56)
                                }
                            }
                        }
                        .background(Color(.systemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16).stroke(Color.gray.opacity(0.3), lineWidth: 1)
                        )
                    }
                }
                .padding()
            }
        }
        .preferredColorScheme(.light)
        .task {
            await load()
        }
    }

    private var filteredClients: [ClientRow] {
        if searchText.isEmpty {
            return clients
        }
        let q = searchText.lowercased()
        return clients.filter {
            $0.name.lowercased().contains(q) ||
            $0.traffic.lowercased().contains(q) ||
            $0.lastCheck.lowercased().contains(q)
        }
    }

    private func clientIcon(for client: ClientRow) -> String {
        if client.type.lowercased().contains("wired") {
            return "briefcase"
        }
        return "wifi"
    }

    private func load() async {
        loading = true
        errorMessage = nil
        do {
            let response = try await APIClient.shared.fetchClients(clusterName: cluster.name)
            clients = response.items
            loading = false
        } catch {
            loading = false
            errorMessage = error.localizedDescription
        }
    }
}

private struct ClusterAlertsTabView: View {
    let cluster: ClusterCard
    @State private var response: IssuesResponse?
    @State private var loading = false
    @State private var errorMessage: String?
    @State private var searchText = ""

    var body: some View {
        ZStack {
            Color(.systemGroupedBackground)
                .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if !loading, response != nil {
                        AIInsightsPanel(scope: .catalystCenter, clusterName: cluster.name)
                    }

                    if let errorMessage {
                        InlineErrorCard(title: "Alert Data Delayed", message: errorMessage)
                    }

                    HStack(spacing: 10) {
                        HStack(spacing: 8) {
                            Image(systemName: "magnifyingglass")
                                .foregroundColor(.gray)
                            TextField("Event name, device details, severity...", text: $searchText)
                                .textInputAutocapitalization(.never)
                                .autocorrectionDisabled()
                        }
                        .padding(10)
                        .background(Color(.secondarySystemBackground))
                        .clipShape(RoundedRectangle(cornerRadius: 12))

                        Text("Filter")
                            .foregroundColor(.blue)
                            .font(.headline)
                    }

                    if groupedAlerts.isEmpty && loading {
                        PlaceholderGroupBox(title: "Loading Alerts", rows: 4)
                    } else {
                        ForEach(groupedAlerts, id: \.priorityLabel) { group in
                            Text(group.priorityLabel)
                                .font(.title3)
                                .fontWeight(.bold)
                                .foregroundColor(Color(.label))

                            VStack(spacing: 0) {
                                ForEach(Array(group.items.enumerated()), id: \.element.id) { idx, issue in
                                    NavigationLink {
                                        AlertDetailView(issue: issue, clusterName: cluster.name)
                                    } label: {
                                        HStack(alignment: .top, spacing: 12) {
                                            Image(systemName: "scope")
                                                .foregroundColor(.gray)
                                                .font(.title3)
                                                .frame(width: 28, height: 28)
                                            VStack(alignment: .leading, spacing: 3) {
                                                Text(alertTitle(issue))
                                                    .font(.title3)
                                                    .foregroundColor(.primary)
                                                Text(displayTimestamp(issue.timestamp))
                                                    .font(.body)
                                                    .foregroundColor(.secondary)
                                            }
                                            Spacer()
                                            Image(systemName: "chevron.right")
                                                .foregroundColor(.gray)
                                                .padding(.top, 6)
                                        }
                                        .padding(.vertical, 14)
                                        .padding(.horizontal, 14)
                                    }
                                    .buttonStyle(.plain)

                                    if idx < group.items.count - 1 {
                                        Divider().overlay(Color.gray.opacity(0.3))
                                            .padding(.leading, 56)
                                    }
                                }
                            }
                            .background(Color(.systemBackground))
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                            .overlay(
                                RoundedRectangle(cornerRadius: 16).stroke(Color.gray.opacity(0.3), lineWidth: 1)
                            )
                        }
                    }
                }
                .padding()
            }
        }
        .preferredColorScheme(.light)
        .task {
            await load()
        }
    }

    private var filteredItems: [IssueItem] {
        let base = response?.items ?? []
        if searchText.isEmpty {
            return base
        }
        let q = searchText.lowercased()
        return base.filter {
            $0.name.lowercased().contains(q) ||
            $0.priority.lowercased().contains(q) ||
            $0.severity.lowercased().contains(q) ||
            $0.status.lowercased().contains(q)
        }
    }

    private var groupedAlerts: [(priorityLabel: String, items: [IssueItem])] {
        let ordered = ["P1", "P2", "P3", "P4"]
        return ordered.compactMap { level in
            let items = filteredItems
                .filter { $0.priority.uppercased() == level }
                .sorted { sortTimestamp($0.timestamp) > sortTimestamp($1.timestamp) }
            if items.isEmpty {
                return nil
            }
            return (priorityLabel: "\(level) ALERTS", items: items)
        }
    }

    private func sortTimestamp(_ ts: String) -> TimeInterval {
        parseDate(ts)?.timeIntervalSince1970 ?? 0
    }

    private func displayTimestamp(_ ts: String) -> String {
        if let parsed = parseDate(ts) {
            let f = DateFormatter()
            f.dateFormat = "MM/dd/yyyy h:mm:ss a"
            return f.string(from: parsed)
        }
        return ts
    }

    private func parseDate(_ ts: String) -> Date? {
        let iso = ISO8601DateFormatter()
        if let d = iso.date(from: ts) { return d }
        let f1 = DateFormatter()
        f1.dateFormat = "yyyy-MM-dd HH:mm:ss"
        if let d = f1.date(from: ts) { return d }
        return nil
    }

    private func alertTitle(_ issue: IssueItem) -> String {
        if issue.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return "Alert"
        }
        return issue.name
    }

    private func load() async {
        loading = true
        errorMessage = nil
        do {
            response = try await APIClient.shared.fetchIssues(clusterName: cluster.name)
            loading = false
        } catch {
            loading = false
            errorMessage = error.localizedDescription
        }
    }
}

private struct ClusterSettingsTabView: View {
    let cluster: ClusterCard

    var body: some View {
        List {
            Section {
                AIInsightsPanel(scope: .catalystCenter, clusterName: cluster.name)
                    .listRowInsets(EdgeInsets())
            }
            Section("Cluster") {
                DetailRow(label: "Name", value: cluster.name)
                DetailRow(label: "Host", value: cluster.host ?? "Unknown")
                DetailRow(label: "Version", value: cluster.clusterVersion ?? "Unknown")
                DetailRow(label: "Cluster Type", value: cluster.clusterType ?? "Single-node cluster")
                DetailRow(label: "Services Health", value: format(cluster.servicesHealthPercent))
            }
        }
    }

    private func format(_ value: Double?) -> String {
        guard let value else { return "-- %" }
        return "\(Int(value))%"
    }
}

private struct DeviceSectionCard: View {
    let title: String
    let items: [ManagedDevice]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
                .foregroundColor(.primary)

            VStack(spacing: 0) {
                ForEach(Array(items.enumerated()), id: \.element.id) { idx, item in
                    NavigationLink {
                        DeviceDetailView(device: item)
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: item.isOnline ? "checkmark.circle.fill" : "minus.circle.fill")
                                .foregroundColor(item.isOnline ? .green : .gray)
                            Text(item.hostname)
                                .foregroundColor(.primary)
                                .lineLimit(1)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .foregroundColor(.gray)
                        }
                        .padding(.vertical, 14)
                        .padding(.horizontal, 12)
                    }
                    .buttonStyle(.plain)

                    if idx < items.count - 1 {
                        Divider().overlay(Color.gray.opacity(0.4))
                            .padding(.leading, 50)
                    }
                }
            }
            .background(Color(.systemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(Color.gray.opacity(0.35), lineWidth: 1)
            )
        }
    }
}

private struct DeviceDetailView: View {
    let device: ManagedDevice

    var body: some View {
        List {
            Section("Device") {
                DetailRow(label: "Hostname", value: device.hostname)
                DetailRow(label: "IP", value: device.ip)
                DetailRow(label: "Version", value: device.version)
                DetailRow(label: "MAC", value: device.mac)
                DetailRow(label: "Serial", value: device.serial)
                DetailRow(label: "Platform", value: device.platform)
            }
        }
        .navigationTitle(device.hostname)
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct ClientDetailView: View {
    let client: ClientRow

    var body: some View {
        List {
            Section("Client") {
                DetailRow(label: "Name", value: client.name)
                DetailRow(label: "Type", value: client.type.uppercased())
                DetailRow(label: "Last Check", value: client.lastCheck)
                DetailRow(label: "Traffic", value: client.traffic)
                DetailRow(label: "Status", value: client.status.uppercased())
            }
        }
        .navigationTitle(client.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct AlertDetailView: View {
    let issue: IssueItem
    let clusterName: String
    @State private var insights: MCPInsights?
    @State private var loadAttempted = false

    var body: some View {
        List {
            Section {
                AlertAIInsightsPanel(insights: insights, loadAttempted: loadAttempted)
                    .listRowInsets(EdgeInsets())
            }
            Section("Alert") {
                DetailRow(label: "Name", value: issue.name)
                DetailRow(label: "Priority", value: issue.priority)
                DetailRow(label: "Severity", value: issue.severity)
                DetailRow(label: "Status", value: issue.status)
                DetailRow(label: "Timestamp", value: issue.timestamp)
                DetailRow(label: "ID", value: issue.issueId)
            }
        }
        .navigationTitle("Alert")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            insights = await APIClient.shared.fetchAlertInsights(issue: issue, clusterName: clusterName)
            loadAttempted = true
        }
    }
}

private struct DeviceInventoryListView: View {
    let clusterName: String
    let title: String
    let category: String

    @State private var response: DeviceInventoryResponse?
    @State private var loading = false
    @State private var errorMessage: String?

    var body: some View {
        Group {
            List {
                if !loading, response != nil {
                    Section {
                        AIInsightsPanel(scope: .devices, clusterName: clusterName)
                            .listRowInsets(EdgeInsets())
                    }
                }
                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .padding(.vertical, 8)
                    }
                }
                Section {
                    if let items = response?.items, !items.isEmpty {
                        ForEach(items) { device in
                            VStack(alignment: .leading, spacing: 6) {
                                Text(device.hostname)
                                    .font(.headline)
                                Text("IP: \(device.ip)")
                                Text("Version: \(device.version)")
                                Text("MAC: \(device.mac)")
                                Text("Serial: \(device.serial)")
                            }
                            .font(.subheadline)
                        }
                    } else if loading {
                        PlaceholderListRows(count: 4)
                    }
                }
            }
        }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await load()
        }
    }

    private func load() async {
        loading = true
        errorMessage = nil
        do {
            response = try await APIClient.shared.fetchDeviceInventory(clusterName: clusterName, category: category)
            loading = false
        } catch {
            loading = false
            errorMessage = error.localizedDescription
        }
    }
}

private struct IssuesListView: View {
    let clusterName: String

    @State private var response: IssuesResponse?
    @State private var loading = false
    @State private var errorMessage: String?

    var body: some View {
        Group {
            List {
                if !loading, response != nil {
                    Section {
                        AIInsightsPanel(scope: .catalystCenter, clusterName: clusterName)
                            .listRowInsets(EdgeInsets())
                    }
                }
                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .padding(.vertical, 8)
                    }
                }
                Section {
                    if let items = response?.items, !items.isEmpty {
                        ForEach(items) { issue in
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Text(issue.name)
                                        .font(.headline)
                                    Spacer()
                                    Text(issue.priority)
                                        .font(.caption)
                                        .fontWeight(.bold)
                                }
                                Text("Severity: \(issue.severity)")
                                Text("Status: \(issue.status)")
                                Text("Timestamp: \(issue.timestamp)")
                            }
                            .font(.subheadline)
                        }
                    } else if loading {
                        PlaceholderListRows(count: 4)
                    }
                }
            }
        }
        .navigationTitle("P1/P2/P3/P4 Issues")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await load()
        }
    }

    private func load() async {
        loading = true
        errorMessage = nil
        do {
            response = try await APIClient.shared.fetchIssues(clusterName: clusterName)
            loading = false
        } catch {
            loading = false
            errorMessage = error.localizedDescription
        }
    }
}

private struct AssuranceDetailView: View {
    let clusterName: String

    @State private var response: AssuranceSummaryResponse?
    @State private var loading = false
    @State private var errorMessage: String?

    var body: some View {
        Group {
            List {
                if !loading, response != nil {
                    Section {
                        AIInsightsPanel(scope: .catalystCenter, clusterName: clusterName)
                            .listRowInsets(EdgeInsets())
                    }
                }
                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .padding(.vertical, 8)
                    }
                }
                Section("Health") {
                    DetailRow(label: "Device Health", value: percentage(response?.assuranceSummary.deviceHealthPercent))
                    DetailRow(label: "Wireless Client Health", value: percentage(response?.assuranceSummary.wirelessClientHealthPercent))
                    DetailRow(label: "Wired Client Health", value: percentage(response?.assuranceSummary.wiredClientHealthPercent))
                    DetailRow(label: "Time Range", value: response?.assuranceSummary.timeRange ?? (loading ? "Loading..." : "Past day"))
                }
                Section("Issues") {
                    DetailRow(label: "P1", value: loading && response == nil ? "--" : "\(response?.issueCounts?.p1 ?? 0)")
                    DetailRow(label: "P2", value: loading && response == nil ? "--" : "\(response?.issueCounts?.p2 ?? 0)")
                    DetailRow(label: "P3", value: loading && response == nil ? "--" : "\(response?.issueCounts?.p3 ?? 0)")
                    DetailRow(label: "P4", value: loading && response == nil ? "--" : "\(response?.issueCounts?.p4 ?? 0)")
                }
            }
        }
        .navigationTitle("Assurance Summary")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await load()
        }
    }

    private func percentage(_ value: Double?) -> String {
        guard let value else { return "-- %" }
        return "\(Int(value))%"
    }

    private func load() async {
        loading = true
        errorMessage = nil
        do {
            response = try await APIClient.shared.fetchAssuranceSummary(clusterName: clusterName)
            loading = false
        } catch {
            loading = false
            errorMessage = error.localizedDescription
        }
    }
}

private struct NonComplianceListView: View {
    let clusterName: String
    @State private var response: NonComplianceResponse?
    @State private var loading = false
    @State private var errorMessage: String?

    var body: some View {
        Group {
            List {
                if !loading, response != nil {
                    Section {
                        AIInsightsPanel(scope: .catalystCenter, clusterName: clusterName)
                            .listRowInsets(EdgeInsets())
                    }
                }
                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .padding(.vertical, 8)
                    }
                }
                Section {
                    if let items = response?.items, !items.isEmpty {
                        ForEach(items) { item in
                            VStack(alignment: .leading, spacing: 6) {
                                Text(item.hostname)
                                    .font(.headline)
                                Text("IP: \(item.ip)")
                                Text("Version: \(item.version)")
                                Text("Serial: \(item.serial)")
                                Text("Reason: \(item.reasons.joined(separator: ", "))")
                                Text("State: \(item.state)")
                                Text("Updated: \(formatEpoch(item.lastUpdateTime))")
                            }
                            .font(.subheadline)
                        }
                    } else if loading {
                        PlaceholderListRows(count: 4)
                    }
                }
            }
        }
        .navigationTitle("Non-Compliance")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await load()
        }
    }

    private func load() async {
        loading = true
        errorMessage = nil
        do {
            response = try await APIClient.shared.fetchNonCompliance(clusterName: clusterName)
            loading = false
        } catch {
            loading = false
            errorMessage = error.localizedDescription
        }
    }
}

private struct VulnerabilitiesListView: View {
    let clusterName: String
    @State private var response: VulnerabilitiesResponse?
    @State private var loading = false
    @State private var errorMessage: String?

    var body: some View {
        Group {
            List {
                if !loading, response != nil {
                    Section {
                        AIInsightsPanel(scope: .catalystCenter, clusterName: clusterName)
                            .listRowInsets(EdgeInsets())
                    }
                }
                if let errorMessage {
                    Section {
                        Text(errorMessage)
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .padding(.vertical, 8)
                    }
                }
                Section {
                    if let items = response?.items, !items.isEmpty {
                        ForEach(items) { item in
                            VStack(alignment: .leading, spacing: 6) {
                                Text(item.hostname)
                                    .font(.headline)
                                Text(item.title)
                                Text("Severity: \(item.severity)")
                                Text("State: \(item.state)")
                                Text("IP: \(item.ip)")
                                Text("Version: \(item.version)")
                                Text("Remediation Supported: \(item.remediationSupported ? "Yes" : "No")")
                                Text("Updated: \(formatEpoch(item.lastUpdateTime))")
                            }
                            .font(.subheadline)
                        }
                    } else if loading {
                        PlaceholderListRows(count: 4)
                    }
                }
            }
        }
        .navigationTitle("Vulnerabilities")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await load()
        }
    }

    private func load() async {
        loading = true
        errorMessage = nil
        do {
            response = try await APIClient.shared.fetchVulnerabilities(clusterName: clusterName)
            loading = false
        } catch {
            loading = false
            errorMessage = error.localizedDescription
        }
    }
}

private func formatEpoch(_ value: Int64?) -> String {
    guard let value, value > 0 else { return "-" }
    let dt = Date(timeIntervalSince1970: TimeInterval(value) / 1000.0)
    let formatter = DateFormatter()
    formatter.dateFormat = "MM/dd/yyyy h:mm a"
    return formatter.string(from: dt)
}

private struct AIInsightsPanel: View {
    let scope: InsightScope
    var clusterName: String? = nil

    @State private var insights: MCPInsights?
    @State private var loadAttempted = false

    var body: some View {
        Group {
            if let insights {
                GroupBox {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("AI Insights")
                                .font(.headline)
                            Spacer()
                            if let source = insights.source {
                                Text(source)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }

                        Text(insights.headline)
                            .font(.subheadline)

                        if !insights.keyMetrics.isEmpty {
                            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                                ForEach(insights.keyMetrics) { metric in
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(metric.value)
                                            .font(.headline)
                                            .foregroundColor(.blue)
                                        Text(metric.label)
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(8)
                                    .background(Color(.secondarySystemBackground))
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                                }
                            }
                        }

                        if !insights.topFindings.isEmpty {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Top Findings")
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                ForEach(insights.topFindings, id: \.self) { finding in
                                    Text("• \(finding)")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            }
                        }

                        if !insights.recommendedActions.isEmpty {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Recommended Actions")
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                ForEach(insights.recommendedActions, id: \.self) { action in
                                    Text("• \(action)")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                    }
                }
            } else if !loadAttempted {
                GroupBox {
                    HStack(spacing: 10) {
                        ProgressView()
                        Text("Loading AI insights...")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
        .task {
            await load()
        }
    }

    private func load() async {
        do {
            insights = try await APIClient.shared.fetchInsights(scope: scope, clusterName: clusterName)
        } catch {
            insights = nil
        }
        loadAttempted = true
    }
}

private struct AlertAIInsightsPanel: View {
    let insights: MCPInsights?
    let loadAttempted: Bool

    var body: some View {
        Group {
            if let insights {
                GroupBox {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("AI Insights")
                                .font(.headline)
                            Spacer()
                            if let source = insights.source {
                                Text(source)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }

                        Text(insights.headline)
                            .font(.subheadline)

                        if !insights.keyMetrics.isEmpty {
                            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                                ForEach(insights.keyMetrics) { metric in
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(metric.value)
                                            .font(.headline)
                                            .foregroundColor(.blue)
                                        Text(metric.label)
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(8)
                                    .background(Color(.secondarySystemBackground))
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                                }
                            }
                        }

                        if !insights.topFindings.isEmpty {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Diagnosis")
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                ForEach(insights.topFindings, id: \.self) { finding in
                                    Text("• \(finding)")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            }
                        }

                        if !insights.recommendedActions.isEmpty {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("How To Fix")
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                ForEach(insights.recommendedActions, id: \.self) { action in
                                    Text("• \(action)")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            }
                        }
                    }
                }
            } else if !loadAttempted {
                GroupBox {
                    HStack(spacing: 10) {
                        ProgressView()
                        Text("Loading AI fix guidance...")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }
}

private struct DetailRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack {
            Text(label)
            Spacer()
            Text(value)
                .foregroundColor(.secondary)
        }
    }
}

private struct InlineErrorCard: View {
    let title: String
    let message: String

    var body: some View {
        GroupBox {
            VStack(alignment: .leading, spacing: 8) {
                Text(title)
                    .font(.headline)
                Text(message)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

private struct ClusterWidgetPlaceholder: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            PlaceholderBar(height: 22)
            PlaceholderBar(width: 110, height: 12)
            HStack {
                PlaceholderMetricCell()
                PlaceholderMetricCell()
            }
            HStack {
                PlaceholderMetricCell()
                PlaceholderMetricCell()
            }
            PlaceholderBar(width: 150, height: 12)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(minHeight: 206, alignment: .topLeading)
        .padding(10)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

private struct PlaceholderMetricCell: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            PlaceholderBar(width: 60, height: 11)
            PlaceholderBar(width: 70, height: 16)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct PlaceholderBar: View {
    var width: CGFloat? = nil
    var height: CGFloat = 14

    var body: some View {
        RoundedRectangle(cornerRadius: 6)
            .fill(Color.gray.opacity(0.18))
            .frame(width: width, height: height)
    }
}

private struct PlaceholderGroupBox: View {
    let title: String
    let rows: Int

    var body: some View {
        GroupBox {
            VStack(alignment: .leading, spacing: 12) {
                Text(title)
                    .font(.headline)
                ForEach(0..<rows, id: \.self) { _ in
                    PlaceholderBar(height: 16)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

private struct PlaceholderListCard: View {
    let rows: Int

    var body: some View {
        VStack(spacing: 0) {
            ForEach(0..<rows, id: \.self) { idx in
                HStack(alignment: .top, spacing: 12) {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.gray.opacity(0.18))
                        .frame(width: 28, height: 28)
                    VStack(alignment: .leading, spacing: 8) {
                        PlaceholderBar(height: 18)
                        PlaceholderBar(width: 120, height: 14)
                        PlaceholderBar(width: 90, height: 14)
                    }
                    Spacer()
                }
                .padding(.vertical, 14)
                .padding(.horizontal, 14)

                if idx < rows - 1 {
                    Divider().overlay(Color.gray.opacity(0.3))
                        .padding(.leading, 56)
                }
            }
        }
        .background(Color(.systemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16).stroke(Color.gray.opacity(0.3), lineWidth: 1)
        )
    }
}

private struct PlaceholderListRows: View {
    let count: Int

    var body: some View {
        ForEach(0..<count, id: \.self) { _ in
            VStack(alignment: .leading, spacing: 8) {
                PlaceholderBar(height: 18)
                PlaceholderBar(width: 140, height: 14)
                PlaceholderBar(width: 120, height: 14)
            }
            .padding(.vertical, 8)
        }
    }
}

private struct DetailTile: View {
    let title: String
    let value: Int?
    let icon: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(.secondary)
            Text(title)
                .font(.headline)
            Text(valueText)
                .font(.title2)
                .fontWeight(.semibold)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: 132, alignment: .topLeading)
        .padding()
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private var valueText: String {
        guard let value else { return "--" }
        return "\(value)"
    }
}

private struct SummaryCountCard: View {
    let title: String
    let value: Int?
    let subtitle: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.subheadline)
                .fontWeight(.semibold)
                .lineLimit(2)

            Text(valueText)
                .font(.title)
                .fontWeight(.bold)
                .foregroundColor(tint)

            Text(subtitle)
                .font(.caption)
                .foregroundColor(.secondary)
                .lineLimit(2)

            Spacer(minLength: 0)

            HStack {
                Spacer()
                Text("View")
                    .font(.caption)
                    .foregroundColor(.blue)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: 132, alignment: .topLeading)
        .padding(12)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }

    private var valueText: String {
        guard let value else { return "--" }
        return "\(value)"
    }
}

private struct AssuranceMetric: View {
    let title: String
    let value: Double?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(percentText)
                .font(.title)
                .foregroundColor(.blue)
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(8)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    private var percentText: String {
        guard let value else { return "-- %" }
        return "\(Int(value))%"
    }
}

private struct PriorityCard: View {
    let title: String
    let value: Int?
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(value.map(String.init) ?? "--")
                .font(.title)
                .fontWeight(.bold)
            Text(title)
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(color)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(Color(.secondarySystemBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}
