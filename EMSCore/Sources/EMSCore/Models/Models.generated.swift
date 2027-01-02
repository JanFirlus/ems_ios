// GENERIERT von tools/gen_models.py aus ems-android (data/*.kt) - nicht von Hand ändern.
// Neu erzeugen: python3 tools/gen_models.py ../ems-android

import Foundation

// Models.kt
public struct AppToken: Codable, Equatable, Sendable {
    public var accessToken: String
    public var expiresIn: Int
    public var refreshToken: String?
    public var username: String
    public var role: String
    public var totpSetupRequired: Bool
    public var recoveryCodesLeft: Int?

    public init(
        accessToken: String,
        expiresIn: Int = 1800,
        refreshToken: String? = nil,
        username: String = "",
        role: String = "user",
        totpSetupRequired: Bool = false,
        recoveryCodesLeft: Int? = nil
    ) {
        self.accessToken = accessToken
        self.expiresIn = expiresIn
        self.refreshToken = refreshToken
        self.username = username
        self.role = role
        self.totpSetupRequired = totpSetupRequired
        self.recoveryCodesLeft = recoveryCodesLeft
    }

    enum CodingKeys: String, CodingKey {
        case accessToken = "access_token"
        case expiresIn = "expires_in"
        case refreshToken = "refresh_token"
        case username = "username"
        case role = "role"
        case totpSetupRequired = "totp_setup_required"
        case recoveryCodesLeft = "recovery_codes_left"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.accessToken = try c.decode(String.self, forKey: .accessToken)
        self.expiresIn = try c.decodeIfPresent(Int.self, forKey: .expiresIn) ?? 1800
        self.refreshToken = try c.decodeIfPresent(String.self, forKey: .refreshToken)
        self.username = try c.decodeIfPresent(String.self, forKey: .username) ?? ""
        self.role = try c.decodeIfPresent(String.self, forKey: .role) ?? "user"
        self.totpSetupRequired = try c.decodeIfPresent(Bool.self, forKey: .totpSetupRequired) ?? false
        self.recoveryCodesLeft = try c.decodeIfPresent(Int.self, forKey: .recoveryCodesLeft)
    }
}

// Models.kt
public struct EnergyFlow: Codable, Equatable, Sendable {
    public var gridImportW: Double?
    public var gridExportW: Double?
    public var houseConsumptionW: Double?
    public var pvProductionW: Double?
    public var consumerW: Double?
    public var batteryPowerW: Double?
    public var batteryPowerSourceCount: Int
    public var batterySocPercent: Double?
    public var gridImportEnergyKwh: Double?
    public var gridExportEnergyKwh: Double?
    public var updatedAt: String?
    public var ageS: Double?
    public var stale: Bool
    public var staleSources: [String]

    public init(
        gridImportW: Double? = nil,
        gridExportW: Double? = nil,
        houseConsumptionW: Double? = nil,
        pvProductionW: Double? = nil,
        consumerW: Double? = nil,
        batteryPowerW: Double? = nil,
        batteryPowerSourceCount: Int = 0,
        batterySocPercent: Double? = nil,
        gridImportEnergyKwh: Double? = nil,
        gridExportEnergyKwh: Double? = nil,
        updatedAt: String? = nil,
        ageS: Double? = nil,
        stale: Bool = false,
        staleSources: [String] = []
    ) {
        self.gridImportW = gridImportW
        self.gridExportW = gridExportW
        self.houseConsumptionW = houseConsumptionW
        self.pvProductionW = pvProductionW
        self.consumerW = consumerW
        self.batteryPowerW = batteryPowerW
        self.batteryPowerSourceCount = batteryPowerSourceCount
        self.batterySocPercent = batterySocPercent
        self.gridImportEnergyKwh = gridImportEnergyKwh
        self.gridExportEnergyKwh = gridExportEnergyKwh
        self.updatedAt = updatedAt
        self.ageS = ageS
        self.stale = stale
        self.staleSources = staleSources
    }

    enum CodingKeys: String, CodingKey {
        case gridImportW = "grid_import_w"
        case gridExportW = "grid_export_w"
        case houseConsumptionW = "house_consumption_w"
        case pvProductionW = "pv_production_w"
        case consumerW = "consumer_w"
        case batteryPowerW = "battery_power_w"
        case batteryPowerSourceCount = "battery_power_source_count"
        case batterySocPercent = "battery_soc_percent"
        case gridImportEnergyKwh = "grid_import_energy_kwh"
        case gridExportEnergyKwh = "grid_export_energy_kwh"
        case updatedAt = "updated_at"
        case ageS = "age_s"
        case stale = "stale"
        case staleSources = "stale_sources"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.gridImportW = try c.decodeIfPresent(Double.self, forKey: .gridImportW)
        self.gridExportW = try c.decodeIfPresent(Double.self, forKey: .gridExportW)
        self.houseConsumptionW = try c.decodeIfPresent(Double.self, forKey: .houseConsumptionW)
        self.pvProductionW = try c.decodeIfPresent(Double.self, forKey: .pvProductionW)
        self.consumerW = try c.decodeIfPresent(Double.self, forKey: .consumerW)
        self.batteryPowerW = try c.decodeIfPresent(Double.self, forKey: .batteryPowerW)
        self.batteryPowerSourceCount = try c.decodeIfPresent(Int.self, forKey: .batteryPowerSourceCount) ?? 0
        self.batterySocPercent = try c.decodeIfPresent(Double.self, forKey: .batterySocPercent)
        self.gridImportEnergyKwh = try c.decodeIfPresent(Double.self, forKey: .gridImportEnergyKwh)
        self.gridExportEnergyKwh = try c.decodeIfPresent(Double.self, forKey: .gridExportEnergyKwh)
        self.updatedAt = try c.decodeIfPresent(String.self, forKey: .updatedAt)
        self.ageS = try c.decodeIfPresent(Double.self, forKey: .ageS)
        self.stale = try c.decodeIfPresent(Bool.self, forKey: .stale) ?? false
        self.staleSources = try c.decodeIfPresent([String].self, forKey: .staleSources) ?? []
    }
}

// Models.kt
public struct EnergySummary: Codable, Equatable, Sendable {
    public var hasData: Bool
    public var totals: [String: Double?]
    public var kpi: JSONObject
    public var period: String?
    public var start: String?
    public var end: String?
    public var bucketCount: Int?
    public var flows: [EnergyFlowKwh]
    public var breakdown: [String: [EnergyDeviceKwh]]

    public init(
        hasData: Bool = false,
        totals: [String: Double?] = [:],
        kpi: JSONObject = [:],
        period: String? = nil,
        start: String? = nil,
        end: String? = nil,
        bucketCount: Int? = nil,
        flows: [EnergyFlowKwh] = [],
        breakdown: [String: [EnergyDeviceKwh]] = [:]
    ) {
        self.hasData = hasData
        self.totals = totals
        self.kpi = kpi
        self.period = period
        self.start = start
        self.end = end
        self.bucketCount = bucketCount
        self.flows = flows
        self.breakdown = breakdown
    }

    enum CodingKeys: String, CodingKey {
        case hasData = "has_data"
        case totals = "totals"
        case kpi = "kpi"
        case period = "period"
        case start = "start"
        case end = "end"
        case bucketCount = "bucket_count"
        case flows = "flows"
        case breakdown = "breakdown"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.hasData = try c.decodeIfPresent(Bool.self, forKey: .hasData) ?? false
        self.totals = try c.decodeIfPresent([String: Double?].self, forKey: .totals) ?? [:]
        self.kpi = try c.decodeIfPresent(JSONObject.self, forKey: .kpi) ?? [:]
        self.period = try c.decodeIfPresent(String.self, forKey: .period)
        self.start = try c.decodeIfPresent(String.self, forKey: .start)
        self.end = try c.decodeIfPresent(String.self, forKey: .end)
        self.bucketCount = try c.decodeIfPresent(Int.self, forKey: .bucketCount)
        self.flows = try c.decodeIfPresent([EnergyFlowKwh].self, forKey: .flows) ?? []
        self.breakdown = try c.decodeIfPresent([String: [EnergyDeviceKwh]].self, forKey: .breakdown) ?? [:]
    }
}

// Models.kt
public struct DeviceStatus: Codable, Equatable, Sendable {
    public var id: String
    public var name: String
    public var category: String
    public var vendor: String
    public var online: Bool
    public var detail: JSONObject
    public var error: String?
    public var updatedAt: String?
    public var ageS: Double?
    public var stale: Bool

    public init(
        id: String,
        name: String,
        category: String,
        vendor: String,
        online: Bool = false,
        detail: JSONObject = [:],
        error: String? = nil,
        updatedAt: String? = nil,
        ageS: Double? = nil,
        stale: Bool = false
    ) {
        self.id = id
        self.name = name
        self.category = category
        self.vendor = vendor
        self.online = online
        self.detail = detail
        self.error = error
        self.updatedAt = updatedAt
        self.ageS = ageS
        self.stale = stale
    }

    enum CodingKeys: String, CodingKey {
        case id = "id"
        case name = "name"
        case category = "category"
        case vendor = "vendor"
        case online = "online"
        case detail = "detail"
        case error = "error"
        case updatedAt = "updated_at"
        case ageS = "age_s"
        case stale = "stale"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try c.decode(String.self, forKey: .id)
        self.name = try c.decode(String.self, forKey: .name)
        self.category = try c.decode(String.self, forKey: .category)
        self.vendor = try c.decode(String.self, forKey: .vendor)
        self.online = try c.decodeIfPresent(Bool.self, forKey: .online) ?? false
        self.detail = try c.decodeIfPresent(JSONObject.self, forKey: .detail) ?? [:]
        self.error = try c.decodeIfPresent(String.self, forKey: .error)
        self.updatedAt = try c.decodeIfPresent(String.self, forKey: .updatedAt)
        self.ageS = try c.decodeIfPresent(Double.self, forKey: .ageS)
        self.stale = try c.decodeIfPresent(Bool.self, forKey: .stale) ?? false
    }
}

// Models.kt
public struct LoadManagementStatus: Codable, Equatable, Sendable {
    public var active: Bool
    public var limitW: Double?
    public var availableW: Double?
    public var devOverrideActive: Bool
    public var devices: [String: JSONObject]
    public var signalState: String
    public var source: Grid14aSource?
    public var testActive: Bool
    public var test: Grid14aTestRun?
    public var minimumW: Double?

    public init(
        active: Bool = false,
        limitW: Double? = nil,
        availableW: Double? = nil,
        devOverrideActive: Bool = false,
        devices: [String: JSONObject] = [:],
        signalState: String = "inactive",
        source: Grid14aSource? = nil,
        testActive: Bool = false,
        test: Grid14aTestRun? = nil,
        minimumW: Double? = nil
    ) {
        self.active = active
        self.limitW = limitW
        self.availableW = availableW
        self.devOverrideActive = devOverrideActive
        self.devices = devices
        self.signalState = signalState
        self.source = source
        self.testActive = testActive
        self.test = test
        self.minimumW = minimumW
    }

    enum CodingKeys: String, CodingKey {
        case active = "active"
        case limitW = "limit_w"
        case availableW = "available_w"
        case devOverrideActive = "dev_override_active"
        case devices = "devices"
        case signalState = "signal_state"
        case source = "source"
        case testActive = "test_active"
        case test = "test"
        case minimumW = "minimum_w"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.active = try c.decodeIfPresent(Bool.self, forKey: .active) ?? false
        self.limitW = try c.decodeIfPresent(Double.self, forKey: .limitW)
        self.availableW = try c.decodeIfPresent(Double.self, forKey: .availableW)
        self.devOverrideActive = try c.decodeIfPresent(Bool.self, forKey: .devOverrideActive) ?? false
        self.devices = try c.decodeIfPresent([String: JSONObject].self, forKey: .devices) ?? [:]
        self.signalState = try c.decodeIfPresent(String.self, forKey: .signalState) ?? "inactive"
        self.source = try c.decodeIfPresent(Grid14aSource.self, forKey: .source)
        self.testActive = try c.decodeIfPresent(Bool.self, forKey: .testActive) ?? false
        self.test = try c.decodeIfPresent(Grid14aTestRun.self, forKey: .test)
        self.minimumW = try c.decodeIfPresent(Double.self, forKey: .minimumW)
    }
}

// Models.kt
public struct PriceSlot: Codable, Equatable, Sendable {
    public var start: String
    public var end: String
    public var priceCtKwh: Double

    public init(
        start: String,
        end: String,
        priceCtKwh: Double
    ) {
        self.start = start
        self.end = end
        self.priceCtKwh = priceCtKwh
    }

    enum CodingKeys: String, CodingKey {
        case start = "start"
        case end = "end"
        case priceCtKwh = "price_ct_kwh"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.start = try c.decode(String.self, forKey: .start)
        self.end = try c.decode(String.self, forKey: .end)
        self.priceCtKwh = try c.decode(Double.self, forKey: .priceCtKwh)
    }
}

// Models.kt
public struct Tariff: Codable, Equatable, Sendable {
    public var productName: String?
    public var timeOfUse: Bool
    public var currentPriceCtKwh: Double?
    public var dispatchActive: Bool
    public var slots: [PriceSlot]

    public init(
        productName: String? = nil,
        timeOfUse: Bool = false,
        currentPriceCtKwh: Double? = nil,
        dispatchActive: Bool = false,
        slots: [PriceSlot] = []
    ) {
        self.productName = productName
        self.timeOfUse = timeOfUse
        self.currentPriceCtKwh = currentPriceCtKwh
        self.dispatchActive = dispatchActive
        self.slots = slots
    }

    enum CodingKeys: String, CodingKey {
        case productName = "product_name"
        case timeOfUse = "time_of_use"
        case currentPriceCtKwh = "current_price_ct_kwh"
        case dispatchActive = "dispatch_active"
        case slots = "slots"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.productName = try c.decodeIfPresent(String.self, forKey: .productName)
        self.timeOfUse = try c.decodeIfPresent(Bool.self, forKey: .timeOfUse) ?? false
        self.currentPriceCtKwh = try c.decodeIfPresent(Double.self, forKey: .currentPriceCtKwh)
        self.dispatchActive = try c.decodeIfPresent(Bool.self, forKey: .dispatchActive) ?? false
        self.slots = try c.decodeIfPresent([PriceSlot].self, forKey: .slots) ?? []
    }
}

// Models.kt
public struct DispatchWindow: Codable, Equatable, Sendable {
    public var start: String
    public var end: String
    public var energyKwh: Double?
    public var type: String?
    public var deviceId: String?

    public init(
        start: String,
        end: String,
        energyKwh: Double? = nil,
        type: String? = nil,
        deviceId: String? = nil
    ) {
        self.start = start
        self.end = end
        self.energyKwh = energyKwh
        self.type = type
        self.deviceId = deviceId
    }

    enum CodingKeys: String, CodingKey {
        case start = "start"
        case end = "end"
        case energyKwh = "energy_kwh"
        case type = "type"
        case deviceId = "device_id"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.start = try c.decode(String.self, forKey: .start)
        self.end = try c.decode(String.self, forKey: .end)
        self.energyKwh = try c.decodeIfPresent(Double.self, forKey: .energyKwh)
        self.type = try c.decodeIfPresent(String.self, forKey: .type)
        self.deviceId = try c.decodeIfPresent(String.self, forKey: .deviceId)
    }
}

// Models.kt
public struct ChargeSchedule: Codable, Equatable, Sendable {
    public var day: String?
    public var time: String?
    public var max: Double?

    public init(
        day: String? = nil,
        time: String? = nil,
        max: Double? = nil
    ) {
        self.day = day
        self.time = time
        self.max = max
    }

    enum CodingKeys: String, CodingKey {
        case day = "day"
        case time = "time"
        case max = "max"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.day = try c.decodeIfPresent(String.self, forKey: .day)
        self.time = try c.decodeIfPresent(String.self, forKey: .time)
        self.max = try c.decodeIfPresent(Double.self, forKey: .max)
    }
}

// Models.kt
public struct TargetLimits: Codable, Equatable, Sendable {
    public var unit: String?
    public var min: Double?
    public var max: Double?
    public var step: Double?
    public var timeFrom: String?
    public var timeTo: String?
    public var timeStep: Double?

    public init(
        unit: String? = nil,
        min: Double? = nil,
        max: Double? = nil,
        step: Double? = nil,
        timeFrom: String? = nil,
        timeTo: String? = nil,
        timeStep: Double? = nil
    ) {
        self.unit = unit
        self.min = min
        self.max = max
        self.step = step
        self.timeFrom = timeFrom
        self.timeTo = timeTo
        self.timeStep = timeStep
    }

    enum CodingKeys: String, CodingKey {
        case unit = "unit"
        case min = "min"
        case max = "max"
        case step = "step"
        case timeFrom = "time_from"
        case timeTo = "time_to"
        case timeStep = "time_step"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.unit = try c.decodeIfPresent(String.self, forKey: .unit)
        self.min = try c.decodeIfPresent(Double.self, forKey: .min)
        self.max = try c.decodeIfPresent(Double.self, forKey: .max)
        self.step = try c.decodeIfPresent(Double.self, forKey: .step)
        self.timeFrom = try c.decodeIfPresent(String.self, forKey: .timeFrom)
        self.timeTo = try c.decodeIfPresent(String.self, forKey: .timeTo)
        self.timeStep = try c.decodeIfPresent(Double.self, forKey: .timeStep)
    }
}

// Models.kt
public struct OctopusDevice: Codable, Equatable, Sendable {
    public var id: String
    public var name: String?
    public var deviceType: String?
    public var provider: String?
    public var state: String?
    public var suspended: Bool?
    public var smartCharging: Bool?
    public var boostActive: Bool
    public var socPercent: Double?
    public var model: String?
    public var batteryKwh: Double?
    public var chargePowerKw: Double?
    public var targetUnit: String?
    public var schedules: [ChargeSchedule]
    public var targetLimits: TargetLimits?
    public var dispatchActive: Bool
    public var planned: [DispatchWindow]
    public var dispatchError: String?
    public var dispatchStale: Bool
    public var targetOverride: [JSONValue]?

    public init(
        id: String,
        name: String? = nil,
        deviceType: String? = nil,
        provider: String? = nil,
        state: String? = nil,
        suspended: Bool? = nil,
        smartCharging: Bool? = nil,
        boostActive: Bool = false,
        socPercent: Double? = nil,
        model: String? = nil,
        batteryKwh: Double? = nil,
        chargePowerKw: Double? = nil,
        targetUnit: String? = nil,
        schedules: [ChargeSchedule] = [],
        targetLimits: TargetLimits? = nil,
        dispatchActive: Bool = false,
        planned: [DispatchWindow] = [],
        dispatchError: String? = nil,
        dispatchStale: Bool = false,
        targetOverride: [JSONValue]? = nil
    ) {
        self.id = id
        self.name = name
        self.deviceType = deviceType
        self.provider = provider
        self.state = state
        self.suspended = suspended
        self.smartCharging = smartCharging
        self.boostActive = boostActive
        self.socPercent = socPercent
        self.model = model
        self.batteryKwh = batteryKwh
        self.chargePowerKw = chargePowerKw
        self.targetUnit = targetUnit
        self.schedules = schedules
        self.targetLimits = targetLimits
        self.dispatchActive = dispatchActive
        self.planned = planned
        self.dispatchError = dispatchError
        self.dispatchStale = dispatchStale
        self.targetOverride = targetOverride
    }

    enum CodingKeys: String, CodingKey {
        case id = "id"
        case name = "name"
        case deviceType = "device_type"
        case provider = "provider"
        case state = "state"
        case suspended = "suspended"
        case smartCharging = "smart_charging"
        case boostActive = "boost_active"
        case socPercent = "soc_percent"
        case model = "model"
        case batteryKwh = "battery_kwh"
        case chargePowerKw = "charge_power_kw"
        case targetUnit = "target_unit"
        case schedules = "schedules"
        case targetLimits = "target_limits"
        case dispatchActive = "dispatch_active"
        case planned = "planned"
        case dispatchError = "dispatch_error"
        case dispatchStale = "dispatch_stale"
        case targetOverride = "target_override"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try c.decode(String.self, forKey: .id)
        self.name = try c.decodeIfPresent(String.self, forKey: .name)
        self.deviceType = try c.decodeIfPresent(String.self, forKey: .deviceType)
        self.provider = try c.decodeIfPresent(String.self, forKey: .provider)
        self.state = try c.decodeIfPresent(String.self, forKey: .state)
        self.suspended = try c.decodeIfPresent(Bool.self, forKey: .suspended)
        self.smartCharging = try c.decodeIfPresent(Bool.self, forKey: .smartCharging)
        self.boostActive = try c.decodeIfPresent(Bool.self, forKey: .boostActive) ?? false
        self.socPercent = try c.decodeIfPresent(Double.self, forKey: .socPercent)
        self.model = try c.decodeIfPresent(String.self, forKey: .model)
        self.batteryKwh = try c.decodeIfPresent(Double.self, forKey: .batteryKwh)
        self.chargePowerKw = try c.decodeIfPresent(Double.self, forKey: .chargePowerKw)
        self.targetUnit = try c.decodeIfPresent(String.self, forKey: .targetUnit)
        self.schedules = try c.decodeIfPresent([ChargeSchedule].self, forKey: .schedules) ?? []
        self.targetLimits = try c.decodeIfPresent(TargetLimits.self, forKey: .targetLimits)
        self.dispatchActive = try c.decodeIfPresent(Bool.self, forKey: .dispatchActive) ?? false
        self.planned = try c.decodeIfPresent([DispatchWindow].self, forKey: .planned) ?? []
        self.dispatchError = try c.decodeIfPresent(String.self, forKey: .dispatchError)
        self.dispatchStale = try c.decodeIfPresent(Bool.self, forKey: .dispatchStale) ?? false
        self.targetOverride = try c.decodeIfPresent([JSONValue].self, forKey: .targetOverride)
    }
}

// Models.kt
public struct OctopusStatus: Codable, Equatable, Sendable {
    public var configured: Bool
    public var state: String?
    public var lastError: String?

    public init(
        configured: Bool = false,
        state: String? = nil,
        lastError: String? = nil
    ) {
        self.configured = configured
        self.state = state
        self.lastError = lastError
    }

    enum CodingKeys: String, CodingKey {
        case configured = "configured"
        case state = "state"
        case lastError = "last_error"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.configured = try c.decodeIfPresent(Bool.self, forKey: .configured) ?? false
        self.state = try c.decodeIfPresent(String.self, forKey: .state)
        self.lastError = try c.decodeIfPresent(String.self, forKey: .lastError)
    }
}

// Models.kt
public struct OctopusDevices: Codable, Equatable, Sendable {
    public var devices: [OctopusDevice]
    public var devicesStale: Bool
    public var dispatchesStale: Bool
    public var dispatchesUpdatedAt: String?

    public init(
        devices: [OctopusDevice] = [],
        devicesStale: Bool = false,
        dispatchesStale: Bool = false,
        dispatchesUpdatedAt: String? = nil
    ) {
        self.devices = devices
        self.devicesStale = devicesStale
        self.dispatchesStale = dispatchesStale
        self.dispatchesUpdatedAt = dispatchesUpdatedAt
    }

    enum CodingKeys: String, CodingKey {
        case devices = "devices"
        case devicesStale = "devices_stale"
        case dispatchesStale = "dispatches_stale"
        case dispatchesUpdatedAt = "dispatches_updated_at"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.devices = try c.decodeIfPresent([OctopusDevice].self, forKey: .devices) ?? []
        self.devicesStale = try c.decodeIfPresent(Bool.self, forKey: .devicesStale) ?? false
        self.dispatchesStale = try c.decodeIfPresent(Bool.self, forKey: .dispatchesStale) ?? false
        self.dispatchesUpdatedAt = try c.decodeIfPresent(String.self, forKey: .dispatchesUpdatedAt)
    }
}

// Models.kt
public struct ChargeDecision: Codable, Equatable, Sendable {
    public var mode: String?
    public var reason: String?
    public var surplusKwh: Double?
    public var neededKwh: Double?

    public init(
        mode: String? = nil,
        reason: String? = nil,
        surplusKwh: Double? = nil,
        neededKwh: Double? = nil
    ) {
        self.mode = mode
        self.reason = reason
        self.surplusKwh = surplusKwh
        self.neededKwh = neededKwh
    }

    enum CodingKeys: String, CodingKey {
        case mode = "mode"
        case reason = "reason"
        case surplusKwh = "surplus_kwh"
        case neededKwh = "needed_kwh"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.mode = try c.decodeIfPresent(String.self, forKey: .mode)
        self.reason = try c.decodeIfPresent(String.self, forKey: .reason)
        self.surplusKwh = try c.decodeIfPresent(Double.self, forKey: .surplusKwh)
        self.neededKwh = try c.decodeIfPresent(Double.self, forKey: .neededKwh)
    }
}

// Models.kt
public struct ChargePointConfig: Codable, Equatable, Sendable {
    public var mode: String
    public var priority: Int?
    public var minAmps: Int
    public var maxAmps: Int
    public var octopusDeviceId: String?
    public var minSurplusKwh: Double
    public var pvMinSharePct: Int?
    public var startDelayS: Int?
    public var stopDelayS: Int?

    public init(
        mode: String = "manual",
        priority: Int? = nil,
        minAmps: Int = 6,
        maxAmps: Int = 16,
        octopusDeviceId: String? = nil,
        minSurplusKwh: Double = 5.0,
        pvMinSharePct: Int? = nil,
        startDelayS: Int? = nil,
        stopDelayS: Int? = nil
    ) {
        self.mode = mode
        self.priority = priority
        self.minAmps = minAmps
        self.maxAmps = maxAmps
        self.octopusDeviceId = octopusDeviceId
        self.minSurplusKwh = minSurplusKwh
        self.pvMinSharePct = pvMinSharePct
        self.startDelayS = startDelayS
        self.stopDelayS = stopDelayS
    }

    enum CodingKeys: String, CodingKey {
        case mode = "mode"
        case priority = "priority"
        case minAmps = "min_amps"
        case maxAmps = "max_amps"
        case octopusDeviceId = "octopus_device_id"
        case minSurplusKwh = "min_surplus_kwh"
        case pvMinSharePct = "pv_min_share_pct"
        case startDelayS = "start_delay_s"
        case stopDelayS = "stop_delay_s"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.mode = try c.decodeIfPresent(String.self, forKey: .mode) ?? "manual"
        self.priority = try c.decodeIfPresent(Int.self, forKey: .priority)
        self.minAmps = try c.decodeIfPresent(Int.self, forKey: .minAmps) ?? 6
        self.maxAmps = try c.decodeIfPresent(Int.self, forKey: .maxAmps) ?? 16
        self.octopusDeviceId = try c.decodeIfPresent(String.self, forKey: .octopusDeviceId)
        self.minSurplusKwh = try c.decodeIfPresent(Double.self, forKey: .minSurplusKwh) ?? 5.0
        self.pvMinSharePct = try c.decodeIfPresent(Int.self, forKey: .pvMinSharePct)
        self.startDelayS = try c.decodeIfPresent(Int.self, forKey: .startDelayS)
        self.stopDelayS = try c.decodeIfPresent(Int.self, forKey: .stopDelayS)
    }
}

// Models.kt
public struct PvStatus: Codable, Equatable, Sendable {
    public var sharePct: Int
    public var thresholdW: Double
    public var availableW: Double?
    public var measured: Bool
    public var state: String
    public var reason: String
    public var startDelayS: Int
    public var stopDelayS: Int
    public var startInS: Int?
    public var stopInS: Int?
    public var targetW: Double
    public var pvW: Double?
    public var batteryW: Double?
    public var gridW: Double?
    public var sourceKnown: Bool
    public var sourceNote: String?
    public var actual: PvActual?

    public init(
        sharePct: Int = 100,
        thresholdW: Double = 0.0,
        availableW: Double? = nil,
        measured: Bool = false,
        state: String = "waiting",
        reason: String = "",
        startDelayS: Int = 60,
        stopDelayS: Int = 300,
        startInS: Int? = nil,
        stopInS: Int? = nil,
        targetW: Double = 0.0,
        pvW: Double? = nil,
        batteryW: Double? = nil,
        gridW: Double? = nil,
        sourceKnown: Bool = true,
        sourceNote: String? = nil,
        actual: PvActual? = nil
    ) {
        self.sharePct = sharePct
        self.thresholdW = thresholdW
        self.availableW = availableW
        self.measured = measured
        self.state = state
        self.reason = reason
        self.startDelayS = startDelayS
        self.stopDelayS = stopDelayS
        self.startInS = startInS
        self.stopInS = stopInS
        self.targetW = targetW
        self.pvW = pvW
        self.batteryW = batteryW
        self.gridW = gridW
        self.sourceKnown = sourceKnown
        self.sourceNote = sourceNote
        self.actual = actual
    }

    enum CodingKeys: String, CodingKey {
        case sharePct = "share_pct"
        case thresholdW = "threshold_w"
        case availableW = "available_w"
        case measured = "measured"
        case state = "state"
        case reason = "reason"
        case startDelayS = "start_delay_s"
        case stopDelayS = "stop_delay_s"
        case startInS = "start_in_s"
        case stopInS = "stop_in_s"
        case targetW = "target_w"
        case pvW = "pv_w"
        case batteryW = "battery_w"
        case gridW = "grid_w"
        case sourceKnown = "source_known"
        case sourceNote = "source_note"
        case actual = "actual"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.sharePct = try c.decodeIfPresent(Int.self, forKey: .sharePct) ?? 100
        self.thresholdW = try c.decodeIfPresent(Double.self, forKey: .thresholdW) ?? 0.0
        self.availableW = try c.decodeIfPresent(Double.self, forKey: .availableW)
        self.measured = try c.decodeIfPresent(Bool.self, forKey: .measured) ?? false
        self.state = try c.decodeIfPresent(String.self, forKey: .state) ?? "waiting"
        self.reason = try c.decodeIfPresent(String.self, forKey: .reason) ?? ""
        self.startDelayS = try c.decodeIfPresent(Int.self, forKey: .startDelayS) ?? 60
        self.stopDelayS = try c.decodeIfPresent(Int.self, forKey: .stopDelayS) ?? 300
        self.startInS = try c.decodeIfPresent(Int.self, forKey: .startInS)
        self.stopInS = try c.decodeIfPresent(Int.self, forKey: .stopInS)
        self.targetW = try c.decodeIfPresent(Double.self, forKey: .targetW) ?? 0.0
        self.pvW = try c.decodeIfPresent(Double.self, forKey: .pvW)
        self.batteryW = try c.decodeIfPresent(Double.self, forKey: .batteryW)
        self.gridW = try c.decodeIfPresent(Double.self, forKey: .gridW)
        self.sourceKnown = try c.decodeIfPresent(Bool.self, forKey: .sourceKnown) ?? true
        self.sourceNote = try c.decodeIfPresent(String.self, forKey: .sourceNote)
        self.actual = try c.decodeIfPresent(PvActual.self, forKey: .actual)
    }
}

// Models.kt
public struct PvActual: Codable, Equatable, Sendable {
    public var carW: Double?
    public var gridW: Double?
    public var batteryW: Double?
    public var pvW: Double?
    public var unknownW: Double?

    public init(
        carW: Double? = nil,
        gridW: Double? = nil,
        batteryW: Double? = nil,
        pvW: Double? = nil,
        unknownW: Double? = nil
    ) {
        self.carW = carW
        self.gridW = gridW
        self.batteryW = batteryW
        self.pvW = pvW
        self.unknownW = unknownW
    }

    enum CodingKeys: String, CodingKey {
        case carW = "car_w"
        case gridW = "grid_w"
        case batteryW = "battery_w"
        case pvW = "pv_w"
        case unknownW = "unknown_w"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.carW = try c.decodeIfPresent(Double.self, forKey: .carW)
        self.gridW = try c.decodeIfPresent(Double.self, forKey: .gridW)
        self.batteryW = try c.decodeIfPresent(Double.self, forKey: .batteryW)
        self.pvW = try c.decodeIfPresent(Double.self, forKey: .pvW)
        self.unknownW = try c.decodeIfPresent(Double.self, forKey: .unknownW)
    }
}

// Models.kt
public struct BatterySupportConfig: Codable, Equatable, Sendable {
    public var enabled: Bool
    public var minSoc: Double
    public var support: Bool
    public var supportMaxW: Double
    public var dischargeLock: Bool
    public var maxAgeS: Double

    public init(
        enabled: Bool = false,
        minSoc: Double = 50.0,
        support: Bool = false,
        supportMaxW: Double = 2000.0,
        dischargeLock: Bool = false,
        maxAgeS: Double = 60.0
    ) {
        self.enabled = enabled
        self.minSoc = minSoc
        self.support = support
        self.supportMaxW = supportMaxW
        self.dischargeLock = dischargeLock
        self.maxAgeS = maxAgeS
    }

    enum CodingKeys: String, CodingKey {
        case enabled = "enabled"
        case minSoc = "min_soc"
        case support = "support"
        case supportMaxW = "support_max_w"
        case dischargeLock = "discharge_lock"
        case maxAgeS = "max_age_s"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.enabled = try c.decodeIfPresent(Bool.self, forKey: .enabled) ?? false
        self.minSoc = try c.decodeIfPresent(Double.self, forKey: .minSoc) ?? 50.0
        self.support = try c.decodeIfPresent(Bool.self, forKey: .support) ?? false
        self.supportMaxW = try c.decodeIfPresent(Double.self, forKey: .supportMaxW) ?? 2000.0
        self.dischargeLock = try c.decodeIfPresent(Bool.self, forKey: .dischargeLock) ?? false
        self.maxAgeS = try c.decodeIfPresent(Double.self, forKey: .maxAgeS) ?? 60.0
    }
}

// Models.kt
public struct BatterySupportDevice: Codable, Equatable, Sendable {
    public var deviceId: String
    public var name: String
    public var soc: Double?
    public var powerW: Double?
    public var canLock: Bool
    public var priceControlled: Bool
    public var problem: String?

    public init(
        deviceId: String,
        name: String,
        soc: Double? = nil,
        powerW: Double? = nil,
        canLock: Bool = false,
        priceControlled: Bool = false,
        problem: String? = nil
    ) {
        self.deviceId = deviceId
        self.name = name
        self.soc = soc
        self.powerW = powerW
        self.canLock = canLock
        self.priceControlled = priceControlled
        self.problem = problem
    }

    enum CodingKeys: String, CodingKey {
        case deviceId = "device_id"
        case name = "name"
        case soc = "soc"
        case powerW = "power_w"
        case canLock = "can_lock"
        case priceControlled = "price_controlled"
        case problem = "problem"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.deviceId = try c.decode(String.self, forKey: .deviceId)
        self.name = try c.decode(String.self, forKey: .name)
        self.soc = try c.decodeIfPresent(Double.self, forKey: .soc)
        self.powerW = try c.decodeIfPresent(Double.self, forKey: .powerW)
        self.canLock = try c.decodeIfPresent(Bool.self, forKey: .canLock) ?? false
        self.priceControlled = try c.decodeIfPresent(Bool.self, forKey: .priceControlled) ?? false
        self.problem = try c.decodeIfPresent(String.self, forKey: .problem)
    }
}

// Models.kt
public struct BatterySupportStatus: Codable, Equatable, Sendable {
    public var enabled: Bool
    public var dataOk: Bool
    public var soc: Double?
    public var powerW: Double?
    public var supportAllowed: Bool
    public var lockAvailable: Bool
    public var lockActive: Bool
    public var lockError: String?
    public var reason: String?
    public var pvSurplusW: Double?
    public var batteryBudgetW: Double?
    public var guardReason: String?
    public var devices: [BatterySupportDevice]

    public init(
        enabled: Bool = false,
        dataOk: Bool = false,
        soc: Double? = nil,
        powerW: Double? = nil,
        supportAllowed: Bool = false,
        lockAvailable: Bool = false,
        lockActive: Bool = false,
        lockError: String? = nil,
        reason: String? = nil,
        pvSurplusW: Double? = nil,
        batteryBudgetW: Double? = nil,
        guardReason: String? = nil,
        devices: [BatterySupportDevice] = []
    ) {
        self.enabled = enabled
        self.dataOk = dataOk
        self.soc = soc
        self.powerW = powerW
        self.supportAllowed = supportAllowed
        self.lockAvailable = lockAvailable
        self.lockActive = lockActive
        self.lockError = lockError
        self.reason = reason
        self.pvSurplusW = pvSurplusW
        self.batteryBudgetW = batteryBudgetW
        self.guardReason = guardReason
        self.devices = devices
    }

    enum CodingKeys: String, CodingKey {
        case enabled = "enabled"
        case dataOk = "data_ok"
        case soc = "soc"
        case powerW = "power_w"
        case supportAllowed = "support_allowed"
        case lockAvailable = "lock_available"
        case lockActive = "lock_active"
        case lockError = "lock_error"
        case reason = "reason"
        case pvSurplusW = "pv_surplus_w"
        case batteryBudgetW = "battery_budget_w"
        case guardReason = "guard_reason"
        case devices = "devices"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.enabled = try c.decodeIfPresent(Bool.self, forKey: .enabled) ?? false
        self.dataOk = try c.decodeIfPresent(Bool.self, forKey: .dataOk) ?? false
        self.soc = try c.decodeIfPresent(Double.self, forKey: .soc)
        self.powerW = try c.decodeIfPresent(Double.self, forKey: .powerW)
        self.supportAllowed = try c.decodeIfPresent(Bool.self, forKey: .supportAllowed) ?? false
        self.lockAvailable = try c.decodeIfPresent(Bool.self, forKey: .lockAvailable) ?? false
        self.lockActive = try c.decodeIfPresent(Bool.self, forKey: .lockActive) ?? false
        self.lockError = try c.decodeIfPresent(String.self, forKey: .lockError)
        self.reason = try c.decodeIfPresent(String.self, forKey: .reason)
        self.pvSurplusW = try c.decodeIfPresent(Double.self, forKey: .pvSurplusW)
        self.batteryBudgetW = try c.decodeIfPresent(Double.self, forKey: .batteryBudgetW)
        self.guardReason = try c.decodeIfPresent(String.self, forKey: .guardReason)
        self.devices = try c.decodeIfPresent([BatterySupportDevice].self, forKey: .devices) ?? []
    }
}

// Models.kt
public struct BatterySupport: Codable, Equatable, Sendable {
    public var config: BatterySupportConfig
    public var status: BatterySupportStatus

    public init(config: BatterySupportConfig = BatterySupportConfig(), status: BatterySupportStatus = BatterySupportStatus()) {
        self.config = config
        self.status = status
    }

    enum CodingKeys: String, CodingKey {
        case config = "config"
        case status = "status"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.config = try c.decodeIfPresent(BatterySupportConfig.self, forKey: .config) ?? BatterySupportConfig()
        self.status = try c.decodeIfPresent(BatterySupportStatus.self, forKey: .status) ?? BatterySupportStatus()
    }
}

// Models.kt
public struct PlanPriorityConfig: Codable, Equatable, Sendable {
    public var enabled: Bool
    public var scope: String
    public var releaseDelayS: Int

    public init(
        enabled: Bool = false,
        scope: String = "limited",
        releaseDelayS: Int = 600
    ) {
        self.enabled = enabled
        self.scope = scope
        self.releaseDelayS = releaseDelayS
    }

    enum CodingKeys: String, CodingKey {
        case enabled = "enabled"
        case scope = "scope"
        case releaseDelayS = "release_delay_s"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.enabled = try c.decodeIfPresent(Bool.self, forKey: .enabled) ?? false
        self.scope = try c.decodeIfPresent(String.self, forKey: .scope) ?? "limited"
        self.releaseDelayS = try c.decodeIfPresent(Int.self, forKey: .releaseDelayS) ?? 600
    }
}

// Models.kt
public struct PlanPriorityStatus: Codable, Equatable, Sendable {
    public var enabled: Bool
    public var scope: String?
    public var order: [String]
    public var yielding: [String]
    public var finished: [String]

    public init(
        enabled: Bool = false,
        scope: String? = nil,
        order: [String] = [],
        yielding: [String] = [],
        finished: [String] = []
    ) {
        self.enabled = enabled
        self.scope = scope
        self.order = order
        self.yielding = yielding
        self.finished = finished
    }

    enum CodingKeys: String, CodingKey {
        case enabled = "enabled"
        case scope = "scope"
        case order = "order"
        case yielding = "yielding"
        case finished = "finished"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.enabled = try c.decodeIfPresent(Bool.self, forKey: .enabled) ?? false
        self.scope = try c.decodeIfPresent(String.self, forKey: .scope)
        self.order = try c.decodeIfPresent([String].self, forKey: .order) ?? []
        self.yielding = try c.decodeIfPresent([String].self, forKey: .yielding) ?? []
        self.finished = try c.decodeIfPresent([String].self, forKey: .finished) ?? []
    }
}

// Models.kt
public struct PlanPriority: Codable, Equatable, Sendable {
    public var config: PlanPriorityConfig
    public var status: PlanPriorityStatus

    public init(config: PlanPriorityConfig = PlanPriorityConfig(), status: PlanPriorityStatus = PlanPriorityStatus()) {
        self.config = config
        self.status = status
    }

    enum CodingKeys: String, CodingKey {
        case config = "config"
        case status = "status"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.config = try c.decodeIfPresent(PlanPriorityConfig.self, forKey: .config) ?? PlanPriorityConfig()
        self.status = try c.decodeIfPresent(PlanPriorityStatus.self, forKey: .status) ?? PlanPriorityStatus()
    }
}

// Models.kt
public struct PointPlanPriority: Codable, Equatable, Sendable {
    public var rank: Int
    public var count: Int
    public var role: String
    public var reason: String
    public var targetAt: String?
    public var targetSource: String
    public var leadId: String?
    public var leadName: String?
    public var releaseInS: Int?

    public init(
        rank: Int = 1,
        count: Int = 1,
        role: String = "lead",
        reason: String = "",
        targetAt: String? = nil,
        targetSource: String = "none",
        leadId: String? = nil,
        leadName: String? = nil,
        releaseInS: Int? = nil
    ) {
        self.rank = rank
        self.count = count
        self.role = role
        self.reason = reason
        self.targetAt = targetAt
        self.targetSource = targetSource
        self.leadId = leadId
        self.leadName = leadName
        self.releaseInS = releaseInS
    }

    enum CodingKeys: String, CodingKey {
        case rank = "rank"
        case count = "count"
        case role = "role"
        case reason = "reason"
        case targetAt = "target_at"
        case targetSource = "target_source"
        case leadId = "lead_id"
        case leadName = "lead_name"
        case releaseInS = "release_in_s"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.rank = try c.decodeIfPresent(Int.self, forKey: .rank) ?? 1
        self.count = try c.decodeIfPresent(Int.self, forKey: .count) ?? 1
        self.role = try c.decodeIfPresent(String.self, forKey: .role) ?? "lead"
        self.reason = try c.decodeIfPresent(String.self, forKey: .reason) ?? ""
        self.targetAt = try c.decodeIfPresent(String.self, forKey: .targetAt)
        self.targetSource = try c.decodeIfPresent(String.self, forKey: .targetSource) ?? "none"
        self.leadId = try c.decodeIfPresent(String.self, forKey: .leadId)
        self.leadName = try c.decodeIfPresent(String.self, forKey: .leadName)
        self.releaseInS = try c.decodeIfPresent(Int.self, forKey: .releaseInS)
    }
}

// Models.kt
public struct ChargePointStatus: Codable, Equatable, Sendable {
    public var mode: String?
    public var effectiveMode: String?
    public var online: Bool?
    public var vehicleConnected: Bool?
    public var powerW: Double?
    public var phases: Int?
    public var targetAmps: Int?
    public var released: Bool?
    public var charging: Bool
    public var limitedBy: String?
    public var limitedNode: String?
    public var note: String?
    public var decision: ChargeDecision?
    public var octopusSynced: Bool?
    public var lastError: String?
    public var octopusDeviceId: String?
    public var octopusSource: String?
    public var pv: PvStatus?
    public var departure: DeparturePlan?
    public var planPriority: PointPlanPriority?
    public var paused: ChargePause?
    public var supply: PointSupply?
    public var session: ChargeSessionInfo?
    public var sessionLimit: SessionLimit?
    public var minCharge: MinCharge?

    public init(
        mode: String? = nil,
        effectiveMode: String? = nil,
        online: Bool? = nil,
        vehicleConnected: Bool? = nil,
        powerW: Double? = nil,
        phases: Int? = nil,
        targetAmps: Int? = nil,
        released: Bool? = nil,
        charging: Bool = false,
        limitedBy: String? = nil,
        limitedNode: String? = nil,
        note: String? = nil,
        decision: ChargeDecision? = nil,
        octopusSynced: Bool? = nil,
        lastError: String? = nil,
        octopusDeviceId: String? = nil,
        octopusSource: String? = nil,
        pv: PvStatus? = nil,
        departure: DeparturePlan? = nil,
        planPriority: PointPlanPriority? = nil,
        paused: ChargePause? = nil,
        supply: PointSupply? = nil,
        session: ChargeSessionInfo? = nil,
        sessionLimit: SessionLimit? = nil,
        minCharge: MinCharge? = nil
    ) {
        self.mode = mode
        self.effectiveMode = effectiveMode
        self.online = online
        self.vehicleConnected = vehicleConnected
        self.powerW = powerW
        self.phases = phases
        self.targetAmps = targetAmps
        self.released = released
        self.charging = charging
        self.limitedBy = limitedBy
        self.limitedNode = limitedNode
        self.note = note
        self.decision = decision
        self.octopusSynced = octopusSynced
        self.lastError = lastError
        self.octopusDeviceId = octopusDeviceId
        self.octopusSource = octopusSource
        self.pv = pv
        self.departure = departure
        self.planPriority = planPriority
        self.paused = paused
        self.supply = supply
        self.session = session
        self.sessionLimit = sessionLimit
        self.minCharge = minCharge
    }

    enum CodingKeys: String, CodingKey {
        case mode = "mode"
        case effectiveMode = "effective_mode"
        case online = "online"
        case vehicleConnected = "vehicle_connected"
        case powerW = "power_w"
        case phases = "phases"
        case targetAmps = "target_amps"
        case released = "released"
        case charging = "charging"
        case limitedBy = "limited_by"
        case limitedNode = "limited_node"
        case note = "note"
        case decision = "decision"
        case octopusSynced = "octopus_synced"
        case lastError = "last_error"
        case octopusDeviceId = "octopus_device_id"
        case octopusSource = "octopus_source"
        case pv = "pv"
        case departure = "departure"
        case planPriority = "plan_priority"
        case paused = "paused"
        case supply = "supply"
        case session = "session"
        case sessionLimit = "session_limit"
        case minCharge = "min_charge"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.mode = try c.decodeIfPresent(String.self, forKey: .mode)
        self.effectiveMode = try c.decodeIfPresent(String.self, forKey: .effectiveMode)
        self.online = try c.decodeIfPresent(Bool.self, forKey: .online)
        self.vehicleConnected = try c.decodeIfPresent(Bool.self, forKey: .vehicleConnected)
        self.powerW = try c.decodeIfPresent(Double.self, forKey: .powerW)
        self.phases = try c.decodeIfPresent(Int.self, forKey: .phases)
        self.targetAmps = try c.decodeIfPresent(Int.self, forKey: .targetAmps)
        self.released = try c.decodeIfPresent(Bool.self, forKey: .released)
        self.charging = try c.decodeIfPresent(Bool.self, forKey: .charging) ?? false
        self.limitedBy = try c.decodeIfPresent(String.self, forKey: .limitedBy)
        self.limitedNode = try c.decodeIfPresent(String.self, forKey: .limitedNode)
        self.note = try c.decodeIfPresent(String.self, forKey: .note)
        self.decision = try c.decodeIfPresent(ChargeDecision.self, forKey: .decision)
        self.octopusSynced = try c.decodeIfPresent(Bool.self, forKey: .octopusSynced)
        self.lastError = try c.decodeIfPresent(String.self, forKey: .lastError)
        self.octopusDeviceId = try c.decodeIfPresent(String.self, forKey: .octopusDeviceId)
        self.octopusSource = try c.decodeIfPresent(String.self, forKey: .octopusSource)
        self.pv = try c.decodeIfPresent(PvStatus.self, forKey: .pv)
        self.departure = try c.decodeIfPresent(DeparturePlan.self, forKey: .departure)
        self.planPriority = try c.decodeIfPresent(PointPlanPriority.self, forKey: .planPriority)
        self.paused = try c.decodeIfPresent(ChargePause.self, forKey: .paused)
        self.supply = try c.decodeIfPresent(PointSupply.self, forKey: .supply)
        self.session = try c.decodeIfPresent(ChargeSessionInfo.self, forKey: .session)
        self.sessionLimit = try c.decodeIfPresent(SessionLimit.self, forKey: .sessionLimit)
        self.minCharge = try c.decodeIfPresent(MinCharge.self, forKey: .minCharge)
    }
}

// Models.kt
public struct PointSupply: Codable, Equatable, Sendable {
    public var scope: SupplyScope
    public var batteries: [SupplyBattery]
    public var excludedBatteries: [SupplyBattery]
    public var summary: String

    public init(
        scope: SupplyScope = SupplyScope(),
        batteries: [SupplyBattery] = [],
        excludedBatteries: [SupplyBattery] = [],
        summary: String = ""
    ) {
        self.scope = scope
        self.batteries = batteries
        self.excludedBatteries = excludedBatteries
        self.summary = summary
    }

    enum CodingKeys: String, CodingKey {
        case scope = "scope"
        case batteries = "batteries"
        case excludedBatteries = "excluded_batteries"
        case summary = "summary"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.scope = try c.decodeIfPresent(SupplyScope.self, forKey: .scope) ?? SupplyScope()
        self.batteries = try c.decodeIfPresent([SupplyBattery].self, forKey: .batteries) ?? []
        self.excludedBatteries = try c.decodeIfPresent([SupplyBattery].self, forKey: .excludedBatteries) ?? []
        self.summary = try c.decodeIfPresent(String.self, forKey: .summary) ?? ""
    }
}

// Models.kt
public struct SupplyScope: Codable, Equatable, Sendable {
    public var id: String
    public var name: String
    public var rawW: Double?
    public var basis: String
    public var note: String?
    public var subtracted: [SupplyArea]

    public init(
        id: String = "grid",
        name: String = "Netzanschluss",
        rawW: Double? = nil,
        basis: String = "unknown",
        note: String? = nil,
        subtracted: [SupplyArea] = []
    ) {
        self.id = id
        self.name = name
        self.rawW = rawW
        self.basis = basis
        self.note = note
        self.subtracted = subtracted
    }

    enum CodingKeys: String, CodingKey {
        case id = "id"
        case name = "name"
        case rawW = "raw_w"
        case basis = "basis"
        case note = "note"
        case subtracted = "subtracted"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try c.decodeIfPresent(String.self, forKey: .id) ?? "grid"
        self.name = try c.decodeIfPresent(String.self, forKey: .name) ?? "Netzanschluss"
        self.rawW = try c.decodeIfPresent(Double.self, forKey: .rawW)
        self.basis = try c.decodeIfPresent(String.self, forKey: .basis) ?? "unknown"
        self.note = try c.decodeIfPresent(String.self, forKey: .note)
        self.subtracted = try c.decodeIfPresent([SupplyArea].self, forKey: .subtracted) ?? []
    }
}

// Models.kt
public struct SupplyArea: Codable, Equatable, Sendable {
    public var id: String
    public var name: String
    public var netW: Double?

    public init(
        id: String = "",
        name: String = "",
        netW: Double? = nil
    ) {
        self.id = id
        self.name = name
        self.netW = netW
    }

    enum CodingKeys: String, CodingKey {
        case id = "id"
        case name = "name"
        case netW = "net_w"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try c.decodeIfPresent(String.self, forKey: .id) ?? ""
        self.name = try c.decodeIfPresent(String.self, forKey: .name) ?? ""
        self.netW = try c.decodeIfPresent(Double.self, forKey: .netW)
    }
}

// Models.kt
public struct SupplyBattery: Codable, Equatable, Sendable {
    public var id: String
    public var name: String
    public var area: String?
    public var reason: String?

    public init(
        id: String = "",
        name: String = "",
        area: String? = nil,
        reason: String? = nil
    ) {
        self.id = id
        self.name = name
        self.area = area
        self.reason = reason
    }

    enum CodingKeys: String, CodingKey {
        case id = "id"
        case name = "name"
        case area = "area"
        case reason = "reason"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try c.decodeIfPresent(String.self, forKey: .id) ?? ""
        self.name = try c.decodeIfPresent(String.self, forKey: .name) ?? ""
        self.area = try c.decodeIfPresent(String.self, forKey: .area)
        self.reason = try c.decodeIfPresent(String.self, forKey: .reason)
    }
}

// Models.kt
public struct ChargePause: Codable, Equatable, Sendable {
    public var since: String?
    public var by: String?
    public var until: String
    public var untilLabel: String?
    public var reason: String?

    public init(
        since: String? = nil,
        by: String? = nil,
        until: String = "unplug",
        untilLabel: String? = nil,
        reason: String? = nil
    ) {
        self.since = since
        self.by = by
        self.until = until
        self.untilLabel = untilLabel
        self.reason = reason
    }

    enum CodingKeys: String, CodingKey {
        case since = "since"
        case by = "by"
        case until = "until"
        case untilLabel = "until_label"
        case reason = "reason"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.since = try c.decodeIfPresent(String.self, forKey: .since)
        self.by = try c.decodeIfPresent(String.self, forKey: .by)
        self.until = try c.decodeIfPresent(String.self, forKey: .until) ?? "unplug"
        self.untilLabel = try c.decodeIfPresent(String.self, forKey: .untilLabel)
        self.reason = try c.decodeIfPresent(String.self, forKey: .reason)
    }
}

// Models.kt
public struct ChargePauseRequest: Codable, Equatable, Sendable {
    public var until: String

    public init(until: String = "unplug") {
        self.until = until
    }

    enum CodingKeys: String, CodingKey {
        case until = "until"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.until = try c.decodeIfPresent(String.self, forKey: .until) ?? "unplug"
    }
}

// Models.kt
public struct ChargePoint: Codable, Equatable, Sendable {
    public var wallboxId: String
    public var name: String
    public var vendor: String
    public var priority: Int
    public var config: ChargePointConfig
    public var status: ChargePointStatus
    public var vehicle: ChargePointVehicle?

    public init(
        wallboxId: String,
        name: String,
        vendor: String = "",
        priority: Int = 100,
        config: ChargePointConfig = ChargePointConfig(),
        status: ChargePointStatus = ChargePointStatus(),
        vehicle: ChargePointVehicle? = nil
    ) {
        self.wallboxId = wallboxId
        self.name = name
        self.vendor = vendor
        self.priority = priority
        self.config = config
        self.status = status
        self.vehicle = vehicle
    }

    enum CodingKeys: String, CodingKey {
        case wallboxId = "wallbox_id"
        case name = "name"
        case vendor = "vendor"
        case priority = "priority"
        case config = "config"
        case status = "status"
        case vehicle = "vehicle"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.wallboxId = try c.decode(String.self, forKey: .wallboxId)
        self.name = try c.decode(String.self, forKey: .name)
        self.vendor = try c.decodeIfPresent(String.self, forKey: .vendor) ?? ""
        self.priority = try c.decodeIfPresent(Int.self, forKey: .priority) ?? 100
        self.config = try c.decodeIfPresent(ChargePointConfig.self, forKey: .config) ?? ChargePointConfig()
        self.status = try c.decodeIfPresent(ChargePointStatus.self, forKey: .status) ?? ChargePointStatus()
        self.vehicle = try c.decodeIfPresent(ChargePointVehicle.self, forKey: .vehicle)
    }
}

// Models.kt
public struct PendingRelease: Codable, Equatable, Sendable {
    public var vehicleId: String
    public var vehicleName: String?
    public var expiresInS: Int
    public var connected: Bool
    public var error: String?

    public init(
        vehicleId: String,
        vehicleName: String? = nil,
        expiresInS: Int = 0,
        connected: Bool = false,
        error: String? = nil
    ) {
        self.vehicleId = vehicleId
        self.vehicleName = vehicleName
        self.expiresInS = expiresInS
        self.connected = connected
        self.error = error
    }

    enum CodingKeys: String, CodingKey {
        case vehicleId = "vehicle_id"
        case vehicleName = "vehicle_name"
        case expiresInS = "expires_in_s"
        case connected = "connected"
        case error = "error"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.vehicleId = try c.decode(String.self, forKey: .vehicleId)
        self.vehicleName = try c.decodeIfPresent(String.self, forKey: .vehicleName)
        self.expiresInS = try c.decodeIfPresent(Int.self, forKey: .expiresInS) ?? 0
        self.connected = try c.decodeIfPresent(Bool.self, forKey: .connected) ?? false
        self.error = try c.decodeIfPresent(String.self, forKey: .error)
    }
}

// Models.kt
public struct ChargePointVehicle: Codable, Equatable, Sendable {
    public var supported: Bool
    public var sessionId: String?
    public var vehicleId: String?
    public var vehicleName: String?
    public var identifiedBy: String?
    public var cardIndex: Int?
    public var startedAt: String?
    public var energyKwh: Double?
    public var driverName: String?
    public var pending: PendingRelease?
    public var error: String?
    public var check: AssignmentCheck?
    public var pendingElsewhere: PendingElsewhere?

    public init(
        supported: Bool = false,
        sessionId: String? = nil,
        vehicleId: String? = nil,
        vehicleName: String? = nil,
        identifiedBy: String? = nil,
        cardIndex: Int? = nil,
        startedAt: String? = nil,
        energyKwh: Double? = nil,
        driverName: String? = nil,
        pending: PendingRelease? = nil,
        error: String? = nil,
        check: AssignmentCheck? = nil,
        pendingElsewhere: PendingElsewhere? = nil
    ) {
        self.supported = supported
        self.sessionId = sessionId
        self.vehicleId = vehicleId
        self.vehicleName = vehicleName
        self.identifiedBy = identifiedBy
        self.cardIndex = cardIndex
        self.startedAt = startedAt
        self.energyKwh = energyKwh
        self.driverName = driverName
        self.pending = pending
        self.error = error
        self.check = check
        self.pendingElsewhere = pendingElsewhere
    }

    enum CodingKeys: String, CodingKey {
        case supported = "supported"
        case sessionId = "session_id"
        case vehicleId = "vehicle_id"
        case vehicleName = "vehicle_name"
        case identifiedBy = "identified_by"
        case cardIndex = "card_index"
        case startedAt = "started_at"
        case energyKwh = "energy_kwh"
        case driverName = "driver_name"
        case pending = "pending"
        case error = "error"
        case check = "check"
        case pendingElsewhere = "pending_elsewhere"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.supported = try c.decodeIfPresent(Bool.self, forKey: .supported) ?? false
        self.sessionId = try c.decodeIfPresent(String.self, forKey: .sessionId)
        self.vehicleId = try c.decodeIfPresent(String.self, forKey: .vehicleId)
        self.vehicleName = try c.decodeIfPresent(String.self, forKey: .vehicleName)
        self.identifiedBy = try c.decodeIfPresent(String.self, forKey: .identifiedBy)
        self.cardIndex = try c.decodeIfPresent(Int.self, forKey: .cardIndex)
        self.startedAt = try c.decodeIfPresent(String.self, forKey: .startedAt)
        self.energyKwh = try c.decodeIfPresent(Double.self, forKey: .energyKwh)
        self.driverName = try c.decodeIfPresent(String.self, forKey: .driverName)
        self.pending = try c.decodeIfPresent(PendingRelease.self, forKey: .pending)
        self.error = try c.decodeIfPresent(String.self, forKey: .error)
        self.check = try c.decodeIfPresent(AssignmentCheck.self, forKey: .check)
        self.pendingElsewhere = try c.decodeIfPresent(PendingElsewhere.self, forKey: .pendingElsewhere)
    }
}

// Models.kt
public struct AssignmentCheck: Codable, Equatable, Sendable {
    public var state: String
    public var text: String?
    public var suspectId: String?
    public var suspectName: String?

    public init(
        state: String = "open",
        text: String? = nil,
        suspectId: String? = nil,
        suspectName: String? = nil
    ) {
        self.state = state
        self.text = text
        self.suspectId = suspectId
        self.suspectName = suspectName
    }

    enum CodingKeys: String, CodingKey {
        case state = "state"
        case text = "text"
        case suspectId = "suspect_id"
        case suspectName = "suspect_name"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.state = try c.decodeIfPresent(String.self, forKey: .state) ?? "open"
        self.text = try c.decodeIfPresent(String.self, forKey: .text)
        self.suspectId = try c.decodeIfPresent(String.self, forKey: .suspectId)
        self.suspectName = try c.decodeIfPresent(String.self, forKey: .suspectName)
    }
}

// Models.kt
public struct PendingElsewhere: Codable, Equatable, Sendable {
    public var wallboxId: String
    public var wallboxName: String?
    public var vehicleId: String
    public var vehicleName: String?

    public init(
        wallboxId: String,
        wallboxName: String? = nil,
        vehicleId: String,
        vehicleName: String? = nil
    ) {
        self.wallboxId = wallboxId
        self.wallboxName = wallboxName
        self.vehicleId = vehicleId
        self.vehicleName = vehicleName
    }

    enum CodingKeys: String, CodingKey {
        case wallboxId = "wallbox_id"
        case wallboxName = "wallbox_name"
        case vehicleId = "vehicle_id"
        case vehicleName = "vehicle_name"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.wallboxId = try c.decode(String.self, forKey: .wallboxId)
        self.wallboxName = try c.decodeIfPresent(String.self, forKey: .wallboxName)
        self.vehicleId = try c.decode(String.self, forKey: .vehicleId)
        self.vehicleName = try c.decodeIfPresent(String.self, forKey: .vehicleName)
    }
}

// Models.kt
public struct Vehicle: Codable, Equatable, Sendable {
    public var id: String
    public var name: String
    public var enabled: Bool
    public var goeCardIndex: Int?
    public var tagUids: [String]
    public var octopusDeviceName: String?
    public var socPercent: Double?
    public var octopusDeviceId: String?
    public var batteryKwh: Double?
    public var apiProvider: String?
    public var live: VehicleLive?
    public var socSource: String?
    public var socEstimated: Bool
    public var socReported: Double?
    public var socAt: String?
    public var socAtKind: String?
    public var socStaleAfterS: Int
    public var socLastPercent: Double?
    public var socLastAt: String?
    public var rangeKm: Double?
    public var minSoc: Double?
    public var minSocBoost: Bool
    public var minKwh: Double?

    public init(
        id: String,
        name: String,
        enabled: Bool = true,
        goeCardIndex: Int? = nil,
        tagUids: [String] = [],
        octopusDeviceName: String? = nil,
        socPercent: Double? = nil,
        octopusDeviceId: String? = nil,
        batteryKwh: Double? = nil,
        apiProvider: String? = nil,
        live: VehicleLive? = nil,
        socSource: String? = nil,
        socEstimated: Bool = false,
        socReported: Double? = nil,
        socAt: String? = nil,
        socAtKind: String? = nil,
        socStaleAfterS: Int = 6 * 3600,
        socLastPercent: Double? = nil,
        socLastAt: String? = nil,
        rangeKm: Double? = nil,
        minSoc: Double? = nil,
        minSocBoost: Bool = true,
        minKwh: Double? = nil
    ) {
        self.id = id
        self.name = name
        self.enabled = enabled
        self.goeCardIndex = goeCardIndex
        self.tagUids = tagUids
        self.octopusDeviceName = octopusDeviceName
        self.socPercent = socPercent
        self.octopusDeviceId = octopusDeviceId
        self.batteryKwh = batteryKwh
        self.apiProvider = apiProvider
        self.live = live
        self.socSource = socSource
        self.socEstimated = socEstimated
        self.socReported = socReported
        self.socAt = socAt
        self.socAtKind = socAtKind
        self.socStaleAfterS = socStaleAfterS
        self.socLastPercent = socLastPercent
        self.socLastAt = socLastAt
        self.rangeKm = rangeKm
        self.minSoc = minSoc
        self.minSocBoost = minSocBoost
        self.minKwh = minKwh
    }

    enum CodingKeys: String, CodingKey {
        case id = "id"
        case name = "name"
        case enabled = "enabled"
        case goeCardIndex = "goe_card_index"
        case tagUids = "tag_uids"
        case octopusDeviceName = "octopus_device_name"
        case socPercent = "soc_percent"
        case octopusDeviceId = "octopus_device_id"
        case batteryKwh = "battery_kwh"
        case apiProvider = "api_provider"
        case live = "live"
        case socSource = "soc_source"
        case socEstimated = "soc_estimated"
        case socReported = "soc_reported"
        case socAt = "soc_at"
        case socAtKind = "soc_at_kind"
        case socStaleAfterS = "soc_stale_after_s"
        case socLastPercent = "soc_last_percent"
        case socLastAt = "soc_last_at"
        case rangeKm = "range_km"
        case minSoc = "min_soc"
        case minSocBoost = "min_soc_boost"
        case minKwh = "min_kwh"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try c.decode(String.self, forKey: .id)
        self.name = try c.decode(String.self, forKey: .name)
        self.enabled = try c.decodeIfPresent(Bool.self, forKey: .enabled) ?? true
        self.goeCardIndex = try c.decodeIfPresent(Int.self, forKey: .goeCardIndex)
        self.tagUids = try c.decodeIfPresent([String].self, forKey: .tagUids) ?? []
        self.octopusDeviceName = try c.decodeIfPresent(String.self, forKey: .octopusDeviceName)
        self.socPercent = try c.decodeIfPresent(Double.self, forKey: .socPercent)
        self.octopusDeviceId = try c.decodeIfPresent(String.self, forKey: .octopusDeviceId)
        self.batteryKwh = try c.decodeIfPresent(Double.self, forKey: .batteryKwh)
        self.apiProvider = try c.decodeIfPresent(String.self, forKey: .apiProvider)
        self.live = try c.decodeIfPresent(VehicleLive.self, forKey: .live)
        self.socSource = try c.decodeIfPresent(String.self, forKey: .socSource)
        self.socEstimated = try c.decodeIfPresent(Bool.self, forKey: .socEstimated) ?? false
        self.socReported = try c.decodeIfPresent(Double.self, forKey: .socReported)
        self.socAt = try c.decodeIfPresent(String.self, forKey: .socAt)
        self.socAtKind = try c.decodeIfPresent(String.self, forKey: .socAtKind)
        self.socStaleAfterS = try c.decodeIfPresent(Int.self, forKey: .socStaleAfterS) ?? 6 * 3600
        self.socLastPercent = try c.decodeIfPresent(Double.self, forKey: .socLastPercent)
        self.socLastAt = try c.decodeIfPresent(String.self, forKey: .socLastAt)
        self.rangeKm = try c.decodeIfPresent(Double.self, forKey: .rangeKm)
        self.minSoc = try c.decodeIfPresent(Double.self, forKey: .minSoc)
        self.minSocBoost = try c.decodeIfPresent(Bool.self, forKey: .minSocBoost) ?? true
        self.minKwh = try c.decodeIfPresent(Double.self, forKey: .minKwh)
    }
}

// Models.kt
public struct AuthorizeRequest: Codable, Equatable, Sendable {
    public var tagUid: String?
    public var vehicleId: String?
    public var wallboxId: String?
    public var move: Bool

    public init(
        tagUid: String? = nil,
        vehicleId: String? = nil,
        wallboxId: String? = nil,
        move: Bool = false
    ) {
        self.tagUid = tagUid
        self.vehicleId = vehicleId
        self.wallboxId = wallboxId
        self.move = move
    }

    enum CodingKeys: String, CodingKey {
        case tagUid = "tag_uid"
        case vehicleId = "vehicle_id"
        case wallboxId = "wallbox_id"
        case move = "move"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.tagUid = try c.decodeIfPresent(String.self, forKey: .tagUid)
        self.vehicleId = try c.decodeIfPresent(String.self, forKey: .vehicleId)
        self.wallboxId = try c.decodeIfPresent(String.self, forKey: .wallboxId)
        self.move = try c.decodeIfPresent(Bool.self, forKey: .move) ?? false
    }
}

// Models.kt
public struct AuthorizeResult: Codable, Equatable, Sendable {
    public var result: String
    public var wallboxId: String
    public var vehicleId: String
    public var vehicleName: String
    public var expiresInS: Int?
    public var note: String?
    public var driverName: String?
    public var wallboxName: String?
    public var wallboxChoice: String?

    public init(
        result: String,
        wallboxId: String,
        vehicleId: String,
        vehicleName: String,
        expiresInS: Int? = nil,
        note: String? = nil,
        driverName: String? = nil,
        wallboxName: String? = nil,
        wallboxChoice: String? = nil
    ) {
        self.result = result
        self.wallboxId = wallboxId
        self.vehicleId = vehicleId
        self.vehicleName = vehicleName
        self.expiresInS = expiresInS
        self.note = note
        self.driverName = driverName
        self.wallboxName = wallboxName
        self.wallboxChoice = wallboxChoice
    }

    enum CodingKeys: String, CodingKey {
        case result = "result"
        case wallboxId = "wallbox_id"
        case vehicleId = "vehicle_id"
        case vehicleName = "vehicle_name"
        case expiresInS = "expires_in_s"
        case note = "note"
        case driverName = "driver_name"
        case wallboxName = "wallbox_name"
        case wallboxChoice = "wallbox_choice"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.result = try c.decode(String.self, forKey: .result)
        self.wallboxId = try c.decode(String.self, forKey: .wallboxId)
        self.vehicleId = try c.decode(String.self, forKey: .vehicleId)
        self.vehicleName = try c.decode(String.self, forKey: .vehicleName)
        self.expiresInS = try c.decodeIfPresent(Int.self, forKey: .expiresInS)
        self.note = try c.decodeIfPresent(String.self, forKey: .note)
        self.driverName = try c.decodeIfPresent(String.self, forKey: .driverName)
        self.wallboxName = try c.decodeIfPresent(String.self, forKey: .wallboxName)
        self.wallboxChoice = try c.decodeIfPresent(String.self, forKey: .wallboxChoice)
    }
}

// Models.kt
public struct SessionVehicleRequest: Codable, Equatable, Sendable {
    public var vehicleId: String

    public init(vehicleId: String) {
        self.vehicleId = vehicleId
    }

    enum CodingKeys: String, CodingKey {
        case vehicleId = "vehicle_id"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.vehicleId = try c.decode(String.self, forKey: .vehicleId)
    }
}

// Models.kt
public struct TagRequest: Codable, Equatable, Sendable {
    public var tagUid: String

    public init(tagUid: String) {
        self.tagUid = tagUid
    }

    enum CodingKeys: String, CodingKey {
        case tagUid = "tag_uid"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.tagUid = try c.decode(String.self, forKey: .tagUid)
    }
}

// Models.kt
public struct GridLimitConfig: Codable, Equatable, Sendable {
    public var enabled: Bool
    public var mainFuseAmps: Int
    public var phases: Int
    public var marginW: Double
    public var maxUnbalanceA: Double?

    public init(
        enabled: Bool = false,
        mainFuseAmps: Int = 35,
        phases: Int = 3,
        marginW: Double = 1000.0,
        maxUnbalanceA: Double? = nil
    ) {
        self.enabled = enabled
        self.mainFuseAmps = mainFuseAmps
        self.phases = phases
        self.marginW = marginW
        self.maxUnbalanceA = maxUnbalanceA
    }

    enum CodingKeys: String, CodingKey {
        case enabled = "enabled"
        case mainFuseAmps = "main_fuse_amps"
        case phases = "phases"
        case marginW = "margin_w"
        case maxUnbalanceA = "max_unbalance_a"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.enabled = try c.decodeIfPresent(Bool.self, forKey: .enabled) ?? false
        self.mainFuseAmps = try c.decodeIfPresent(Int.self, forKey: .mainFuseAmps) ?? 35
        self.phases = try c.decodeIfPresent(Int.self, forKey: .phases) ?? 3
        self.marginW = try c.decodeIfPresent(Double.self, forKey: .marginW) ?? 1000.0
        self.maxUnbalanceA = try c.decodeIfPresent(Double.self, forKey: .maxUnbalanceA)
    }
}

// Models.kt
public struct GridLimitStatus: Codable, Equatable, Sendable {
    public var limitW: Double?
    public var gridImportW: Double?
    public var gridExportW: Double?
    public var chargingW: Double?
    public var surplusW: Double?
    public var baselineW: Double?
    public var headroomW: Double?
    public var freeW: Double?
    public var basis: String?
    public var limiting: Bool
    public var note: String?

    public init(
        limitW: Double? = nil,
        gridImportW: Double? = nil,
        gridExportW: Double? = nil,
        chargingW: Double? = nil,
        surplusW: Double? = nil,
        baselineW: Double? = nil,
        headroomW: Double? = nil,
        freeW: Double? = nil,
        basis: String? = nil,
        limiting: Bool = false,
        note: String? = nil
    ) {
        self.limitW = limitW
        self.gridImportW = gridImportW
        self.gridExportW = gridExportW
        self.chargingW = chargingW
        self.surplusW = surplusW
        self.baselineW = baselineW
        self.headroomW = headroomW
        self.freeW = freeW
        self.basis = basis
        self.limiting = limiting
        self.note = note
    }

    enum CodingKeys: String, CodingKey {
        case limitW = "limit_w"
        case gridImportW = "grid_import_w"
        case gridExportW = "grid_export_w"
        case chargingW = "charging_w"
        case surplusW = "surplus_w"
        case baselineW = "baseline_w"
        case headroomW = "headroom_w"
        case freeW = "free_w"
        case basis = "basis"
        case limiting = "limiting"
        case note = "note"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.limitW = try c.decodeIfPresent(Double.self, forKey: .limitW)
        self.gridImportW = try c.decodeIfPresent(Double.self, forKey: .gridImportW)
        self.gridExportW = try c.decodeIfPresent(Double.self, forKey: .gridExportW)
        self.chargingW = try c.decodeIfPresent(Double.self, forKey: .chargingW)
        self.surplusW = try c.decodeIfPresent(Double.self, forKey: .surplusW)
        self.baselineW = try c.decodeIfPresent(Double.self, forKey: .baselineW)
        self.headroomW = try c.decodeIfPresent(Double.self, forKey: .headroomW)
        self.freeW = try c.decodeIfPresent(Double.self, forKey: .freeW)
        self.basis = try c.decodeIfPresent(String.self, forKey: .basis)
        self.limiting = try c.decodeIfPresent(Bool.self, forKey: .limiting) ?? false
        self.note = try c.decodeIfPresent(String.self, forKey: .note)
    }
}

// Models.kt
public struct GridLimit: Codable, Equatable, Sendable {
    public var config: GridLimitConfig
    public var limitW: Double
    public var status: GridLimitStatus

    public init(
        config: GridLimitConfig = GridLimitConfig(),
        limitW: Double = 0.0,
        status: GridLimitStatus = GridLimitStatus()
    ) {
        self.config = config
        self.limitW = limitW
        self.status = status
    }

    enum CodingKeys: String, CodingKey {
        case config = "config"
        case limitW = "limit_w"
        case status = "status"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.config = try c.decodeIfPresent(GridLimitConfig.self, forKey: .config) ?? GridLimitConfig()
        self.limitW = try c.decodeIfPresent(Double.self, forKey: .limitW) ?? 0.0
        self.status = try c.decodeIfPresent(GridLimitStatus.self, forKey: .status) ?? GridLimitStatus()
    }
}

// Models.kt
public struct ChargeModeOption: Codable, Equatable, Sendable {
    public var id: String
    public var label: String
    public var needsOctopus: Bool
    public var baseLabel: String?
    public var provider: String?
    public var available: Bool
    public var hint: String?
    public var unavailableReason: String?

    public init(
        id: String,
        label: String,
        needsOctopus: Bool = false,
        baseLabel: String? = nil,
        provider: String? = nil,
        available: Bool = true,
        hint: String? = nil,
        unavailableReason: String? = nil
    ) {
        self.id = id
        self.label = label
        self.needsOctopus = needsOctopus
        self.baseLabel = baseLabel
        self.provider = provider
        self.available = available
        self.hint = hint
        self.unavailableReason = unavailableReason
    }

    enum CodingKeys: String, CodingKey {
        case id = "id"
        case label = "label"
        case needsOctopus = "needs_octopus"
        case baseLabel = "base_label"
        case provider = "provider"
        case available = "available"
        case hint = "hint"
        case unavailableReason = "unavailable_reason"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try c.decode(String.self, forKey: .id)
        self.label = try c.decode(String.self, forKey: .label)
        self.needsOctopus = try c.decodeIfPresent(Bool.self, forKey: .needsOctopus) ?? false
        self.baseLabel = try c.decodeIfPresent(String.self, forKey: .baseLabel)
        self.provider = try c.decodeIfPresent(String.self, forKey: .provider)
        self.available = try c.decodeIfPresent(Bool.self, forKey: .available) ?? true
        self.hint = try c.decodeIfPresent(String.self, forKey: .hint)
        self.unavailableReason = try c.decodeIfPresent(String.self, forKey: .unavailableReason)
    }
}

// Models.kt
public struct ChargingOverview: Codable, Equatable, Sendable {
    public var points: [ChargePoint]
    public var grid: GridLimit
    public var battery: BatterySupport?
    public var planPriority: PlanPriority?
    public var modes: [ChargeModeOption]
    public var updatedAt: String?
    public var ageS: Double?

    public init(
        points: [ChargePoint] = [],
        grid: GridLimit = GridLimit(),
        battery: BatterySupport? = nil,
        planPriority: PlanPriority? = nil,
        modes: [ChargeModeOption] = [],
        updatedAt: String? = nil,
        ageS: Double? = nil
    ) {
        self.points = points
        self.grid = grid
        self.battery = battery
        self.planPriority = planPriority
        self.modes = modes
        self.updatedAt = updatedAt
        self.ageS = ageS
    }

    enum CodingKeys: String, CodingKey {
        case points = "points"
        case grid = "grid"
        case battery = "battery"
        case planPriority = "plan_priority"
        case modes = "modes"
        case updatedAt = "updated_at"
        case ageS = "age_s"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.points = try c.decodeIfPresent([ChargePoint].self, forKey: .points) ?? []
        self.grid = try c.decodeIfPresent(GridLimit.self, forKey: .grid) ?? GridLimit()
        self.battery = try c.decodeIfPresent(BatterySupport.self, forKey: .battery)
        self.planPriority = try c.decodeIfPresent(PlanPriority.self, forKey: .planPriority)
        self.modes = try c.decodeIfPresent([ChargeModeOption].self, forKey: .modes) ?? []
        self.updatedAt = try c.decodeIfPresent(String.self, forKey: .updatedAt)
        self.ageS = try c.decodeIfPresent(Double.self, forKey: .ageS)
    }
}

// Models.kt
public struct AssistantProvider: Codable, Equatable, Sendable {
    public var id: String
    public var label: String
    public var configured: Bool
    public var model: String

    public init(
        id: String,
        label: String,
        configured: Bool = false,
        model: String = ""
    ) {
        self.id = id
        self.label = label
        self.configured = configured
        self.model = model
    }

    enum CodingKeys: String, CodingKey {
        case id = "id"
        case label = "label"
        case configured = "configured"
        case model = "model"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try c.decode(String.self, forKey: .id)
        self.label = try c.decode(String.self, forKey: .label)
        self.configured = try c.decodeIfPresent(Bool.self, forKey: .configured) ?? false
        self.model = try c.decodeIfPresent(String.self, forKey: .model) ?? ""
    }
}

// Models.kt
public struct AssistantStatus: Codable, Equatable, Sendable {
    public var configured: Bool
    public var model: String
    public var defaultProvider: String?
    public var providers: [AssistantProvider]

    public init(
        configured: Bool = false,
        model: String = "",
        defaultProvider: String? = nil,
        providers: [AssistantProvider] = []
    ) {
        self.configured = configured
        self.model = model
        self.defaultProvider = defaultProvider
        self.providers = providers
    }

    enum CodingKeys: String, CodingKey {
        case configured = "configured"
        case model = "model"
        case defaultProvider = "default_provider"
        case providers = "providers"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.configured = try c.decodeIfPresent(Bool.self, forKey: .configured) ?? false
        self.model = try c.decodeIfPresent(String.self, forKey: .model) ?? ""
        self.defaultProvider = try c.decodeIfPresent(String.self, forKey: .defaultProvider)
        self.providers = try c.decodeIfPresent([AssistantProvider].self, forKey: .providers) ?? []
    }
}

// Models.kt
public struct ChatRequest: Codable, Equatable, Sendable {
    public var message: String
    public var conversationId: String?
    public var provider: String?

    public init(
        message: String,
        conversationId: String? = nil,
        provider: String? = nil
    ) {
        self.message = message
        self.conversationId = conversationId
        self.provider = provider
    }

    enum CodingKeys: String, CodingKey {
        case message = "message"
        case conversationId = "conversation_id"
        case provider = "provider"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.message = try c.decode(String.self, forKey: .message)
        self.conversationId = try c.decodeIfPresent(String.self, forKey: .conversationId)
        self.provider = try c.decodeIfPresent(String.self, forKey: .provider)
    }
}

// Models.kt
public struct ChatReply: Codable, Equatable, Sendable {
    public var conversationId: String
    public var reply: String
    public var toolsUsed: [String]
    public var model: String
    public var provider: String
    public var providerLabel: String
    public var newConversation: Bool

    public init(
        conversationId: String,
        reply: String,
        toolsUsed: [String] = [],
        model: String = "",
        provider: String = "",
        providerLabel: String = "",
        newConversation: Bool = false
    ) {
        self.conversationId = conversationId
        self.reply = reply
        self.toolsUsed = toolsUsed
        self.model = model
        self.provider = provider
        self.providerLabel = providerLabel
        self.newConversation = newConversation
    }

    enum CodingKeys: String, CodingKey {
        case conversationId = "conversation_id"
        case reply = "reply"
        case toolsUsed = "tools_used"
        case model = "model"
        case provider = "provider"
        case providerLabel = "provider_label"
        case newConversation = "new_conversation"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.conversationId = try c.decode(String.self, forKey: .conversationId)
        self.reply = try c.decode(String.self, forKey: .reply)
        self.toolsUsed = try c.decodeIfPresent([String].self, forKey: .toolsUsed) ?? []
        self.model = try c.decodeIfPresent(String.self, forKey: .model) ?? ""
        self.provider = try c.decodeIfPresent(String.self, forKey: .provider) ?? ""
        self.providerLabel = try c.decodeIfPresent(String.self, forKey: .providerLabel) ?? ""
        self.newConversation = try c.decodeIfPresent(Bool.self, forKey: .newConversation) ?? false
    }
}

// Models.kt
public struct AppSession: Codable, Equatable, Sendable {
    public var id: String
    public var deviceName: String
    public var createdAt: String?
    public var lastUsedAt: String?
    public var current: Bool

    public init(
        id: String,
        deviceName: String,
        createdAt: String? = nil,
        lastUsedAt: String? = nil,
        current: Bool = false
    ) {
        self.id = id
        self.deviceName = deviceName
        self.createdAt = createdAt
        self.lastUsedAt = lastUsedAt
        self.current = current
    }

    enum CodingKeys: String, CodingKey {
        case id = "id"
        case deviceName = "device_name"
        case createdAt = "created_at"
        case lastUsedAt = "last_used_at"
        case current = "current"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try c.decode(String.self, forKey: .id)
        self.deviceName = try c.decode(String.self, forKey: .deviceName)
        self.createdAt = try c.decodeIfPresent(String.self, forKey: .createdAt)
        self.lastUsedAt = try c.decodeIfPresent(String.self, forKey: .lastUsedAt)
        self.current = try c.decodeIfPresent(Bool.self, forKey: .current) ?? false
    }
}

// Models.kt
public struct Me: Codable, Equatable, Sendable {
    public var id: String
    public var username: String
    public var role: String
    public var totpEnabled: Bool
    public var totpRequired: Bool

    public init(
        id: String,
        username: String,
        role: String,
        totpEnabled: Bool = false,
        totpRequired: Bool = false
    ) {
        self.id = id
        self.username = username
        self.role = role
        self.totpEnabled = totpEnabled
        self.totpRequired = totpRequired
    }

    enum CodingKeys: String, CodingKey {
        case id = "id"
        case username = "username"
        case role = "role"
        case totpEnabled = "totp_enabled"
        case totpRequired = "totp_required"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try c.decode(String.self, forKey: .id)
        self.username = try c.decode(String.self, forKey: .username)
        self.role = try c.decode(String.self, forKey: .role)
        self.totpEnabled = try c.decodeIfPresent(Bool.self, forKey: .totpEnabled) ?? false
        self.totpRequired = try c.decodeIfPresent(Bool.self, forKey: .totpRequired) ?? false
    }
}

// Models.kt
public struct TwoFactorStatus: Codable, Equatable, Sendable {
    public var enabled: Bool
    public var required: Bool
    public var recoveryCodesLeft: Int
    public var enabledAt: String?

    public init(
        enabled: Bool = false,
        required: Bool = false,
        recoveryCodesLeft: Int = 0,
        enabledAt: String? = nil
    ) {
        self.enabled = enabled
        self.required = required
        self.recoveryCodesLeft = recoveryCodesLeft
        self.enabledAt = enabledAt
    }

    enum CodingKeys: String, CodingKey {
        case enabled = "enabled"
        case required = "required"
        case recoveryCodesLeft = "recovery_codes_left"
        case enabledAt = "enabled_at"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.enabled = try c.decodeIfPresent(Bool.self, forKey: .enabled) ?? false
        self.required = try c.decodeIfPresent(Bool.self, forKey: .required) ?? false
        self.recoveryCodesLeft = try c.decodeIfPresent(Int.self, forKey: .recoveryCodesLeft) ?? 0
        self.enabledAt = try c.decodeIfPresent(String.self, forKey: .enabledAt)
    }
}

// Models.kt
public struct TwoFactorSetup: Codable, Equatable, Sendable {
    public var secret: String
    public var otpauthUri: String
    public var issuer: String
    public var digits: Int
    public var period: Int

    public init(
        secret: String,
        otpauthUri: String,
        issuer: String = "",
        digits: Int = 6,
        period: Int = 30
    ) {
        self.secret = secret
        self.otpauthUri = otpauthUri
        self.issuer = issuer
        self.digits = digits
        self.period = period
    }

    enum CodingKeys: String, CodingKey {
        case secret = "secret"
        case otpauthUri = "otpauth_uri"
        case issuer = "issuer"
        case digits = "digits"
        case period = "period"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.secret = try c.decode(String.self, forKey: .secret)
        self.otpauthUri = try c.decode(String.self, forKey: .otpauthUri)
        self.issuer = try c.decodeIfPresent(String.self, forKey: .issuer) ?? ""
        self.digits = try c.decodeIfPresent(Int.self, forKey: .digits) ?? 6
        self.period = try c.decodeIfPresent(Int.self, forKey: .period) ?? 30
    }
}

// Models.kt
public struct RecoveryCodes: Codable, Equatable, Sendable {
    public var recoveryCodes: [String]

    public init(recoveryCodes: [String] = []) {
        self.recoveryCodes = recoveryCodes
    }

    enum CodingKeys: String, CodingKey {
        case recoveryCodes = "recovery_codes"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.recoveryCodes = try c.decodeIfPresent([String].self, forKey: .recoveryCodes) ?? []
    }
}

// Models.kt
public struct DeviceInfo: Codable, Equatable, Sendable {
    public var id: String
    public var name: String
    public var category: String
    public var vendor: String
    public var enabled: Bool
    public var role: String?
    public var effectiveGroup: String?
    public var controllable: Bool
    public var circuitId: String?
    public var phase: String?

    public init(
        id: String,
        name: String,
        category: String,
        vendor: String = "",
        enabled: Bool = true,
        role: String? = nil,
        effectiveGroup: String? = nil,
        controllable: Bool = false,
        circuitId: String? = nil,
        phase: String? = nil
    ) {
        self.id = id
        self.name = name
        self.category = category
        self.vendor = vendor
        self.enabled = enabled
        self.role = role
        self.effectiveGroup = effectiveGroup
        self.controllable = controllable
        self.circuitId = circuitId
        self.phase = phase
    }

    enum CodingKeys: String, CodingKey {
        case id = "id"
        case name = "name"
        case category = "category"
        case vendor = "vendor"
        case enabled = "enabled"
        case role = "role"
        case effectiveGroup = "effective_group"
        case controllable = "controllable"
        case circuitId = "circuit_id"
        case phase = "phase"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try c.decode(String.self, forKey: .id)
        self.name = try c.decode(String.self, forKey: .name)
        self.category = try c.decode(String.self, forKey: .category)
        self.vendor = try c.decodeIfPresent(String.self, forKey: .vendor) ?? ""
        self.enabled = try c.decodeIfPresent(Bool.self, forKey: .enabled) ?? true
        self.role = try c.decodeIfPresent(String.self, forKey: .role)
        self.effectiveGroup = try c.decodeIfPresent(String.self, forKey: .effectiveGroup)
        self.controllable = try c.decodeIfPresent(Bool.self, forKey: .controllable) ?? false
        self.circuitId = try c.decodeIfPresent(String.self, forKey: .circuitId)
        self.phase = try c.decodeIfPresent(String.self, forKey: .phase)
    }
}

// Models.kt
public struct CircuitLive: Codable, Equatable, Sendable {
    public var loadW: Double?
    public var basis: String
    public var currentsA: [Double]?
    public var limitW: Double?
    public var phaseLimitA: Double?
    public var headroomW: Double?
    public var unbalanceA: Double?
    public var utilization: Double?
    public var state: String
    public var unassignedW: Double?
    public var meterError: String?

    public init(
        loadW: Double? = nil,
        basis: String = "unknown",
        currentsA: [Double]? = nil,
        limitW: Double? = nil,
        phaseLimitA: Double? = nil,
        headroomW: Double? = nil,
        unbalanceA: Double? = nil,
        utilization: Double? = nil,
        state: String = "unknown",
        unassignedW: Double? = nil,
        meterError: String? = nil
    ) {
        self.loadW = loadW
        self.basis = basis
        self.currentsA = currentsA
        self.limitW = limitW
        self.phaseLimitA = phaseLimitA
        self.headroomW = headroomW
        self.unbalanceA = unbalanceA
        self.utilization = utilization
        self.state = state
        self.unassignedW = unassignedW
        self.meterError = meterError
    }

    enum CodingKeys: String, CodingKey {
        case loadW = "load_w"
        case basis = "basis"
        case currentsA = "currents_a"
        case limitW = "limit_w"
        case phaseLimitA = "phase_limit_a"
        case headroomW = "headroom_w"
        case unbalanceA = "unbalance_a"
        case utilization = "utilization"
        case state = "state"
        case unassignedW = "unassigned_w"
        case meterError = "meter_error"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.loadW = try c.decodeIfPresent(Double.self, forKey: .loadW)
        self.basis = try c.decodeIfPresent(String.self, forKey: .basis) ?? "unknown"
        self.currentsA = try c.decodeIfPresent([Double].self, forKey: .currentsA)
        self.limitW = try c.decodeIfPresent(Double.self, forKey: .limitW)
        self.phaseLimitA = try c.decodeIfPresent(Double.self, forKey: .phaseLimitA)
        self.headroomW = try c.decodeIfPresent(Double.self, forKey: .headroomW)
        self.unbalanceA = try c.decodeIfPresent(Double.self, forKey: .unbalanceA)
        self.utilization = try c.decodeIfPresent(Double.self, forKey: .utilization)
        self.state = try c.decodeIfPresent(String.self, forKey: .state) ?? "unknown"
        self.unassignedW = try c.decodeIfPresent(Double.self, forKey: .unassignedW)
        self.meterError = try c.decodeIfPresent(String.self, forKey: .meterError)
    }
}

// Models.kt
public struct CircuitDevice: Codable, Equatable, Sendable {
    public var id: String
    public var name: String
    public var category: String
    public var group: String
    public var phase: String?
    public var powerW: Double?
    public var controllable: Bool
    public var regulated: Bool
    public var intervention: String?

    public init(
        id: String,
        name: String,
        category: String = "",
        group: String = "other",
        phase: String? = nil,
        powerW: Double? = nil,
        controllable: Bool = false,
        regulated: Bool = false,
        intervention: String? = nil
    ) {
        self.id = id
        self.name = name
        self.category = category
        self.group = group
        self.phase = phase
        self.powerW = powerW
        self.controllable = controllable
        self.regulated = regulated
        self.intervention = intervention
    }

    enum CodingKeys: String, CodingKey {
        case id = "id"
        case name = "name"
        case category = "category"
        case group = "group"
        case phase = "phase"
        case powerW = "power_w"
        case controllable = "controllable"
        case regulated = "regulated"
        case intervention = "intervention"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try c.decode(String.self, forKey: .id)
        self.name = try c.decode(String.self, forKey: .name)
        self.category = try c.decodeIfPresent(String.self, forKey: .category) ?? ""
        self.group = try c.decodeIfPresent(String.self, forKey: .group) ?? "other"
        self.phase = try c.decodeIfPresent(String.self, forKey: .phase)
        self.powerW = try c.decodeIfPresent(Double.self, forKey: .powerW)
        self.controllable = try c.decodeIfPresent(Bool.self, forKey: .controllable) ?? false
        self.regulated = try c.decodeIfPresent(Bool.self, forKey: .regulated) ?? false
        self.intervention = try c.decodeIfPresent(String.self, forKey: .intervention)
    }
}

// Models.kt
public struct CircuitNode: Codable, Equatable, Sendable {
    public var id: String
    public var name: String
    public var parentId: String?
    public var kind: String
    public var isRoot: Bool
    public var fuseAmps: Double?
    public var phases: Int
    public var phase: String?
    public var limitW: Double?
    public var marginW: Double
    public var maxUnbalanceA: Double?
    public var enforce: Bool
    public var boundary: String
    public var inParentMeter: Bool
    public var meterWarning: String?
    public var live: CircuitLive
    public var devices: [CircuitDevice]
    public var children: [CircuitNode]

    public init(
        id: String,
        name: String,
        parentId: String? = nil,
        kind: String = "circuit",
        isRoot: Bool = false,
        fuseAmps: Double? = nil,
        phases: Int = 3,
        phase: String? = nil,
        limitW: Double? = nil,
        marginW: Double = 0.0,
        maxUnbalanceA: Double? = nil,
        enforce: Bool = true,
        boundary: String = "none",
        inParentMeter: Bool = true,
        meterWarning: String? = nil,
        live: CircuitLive = CircuitLive(),
        devices: [CircuitDevice] = [],
        children: [CircuitNode] = []
    ) {
        self.id = id
        self.name = name
        self.parentId = parentId
        self.kind = kind
        self.isRoot = isRoot
        self.fuseAmps = fuseAmps
        self.phases = phases
        self.phase = phase
        self.limitW = limitW
        self.marginW = marginW
        self.maxUnbalanceA = maxUnbalanceA
        self.enforce = enforce
        self.boundary = boundary
        self.inParentMeter = inParentMeter
        self.meterWarning = meterWarning
        self.live = live
        self.devices = devices
        self.children = children
    }

    enum CodingKeys: String, CodingKey {
        case id = "id"
        case name = "name"
        case parentId = "parent_id"
        case kind = "kind"
        case isRoot = "is_root"
        case fuseAmps = "fuse_amps"
        case phases = "phases"
        case phase = "phase"
        case limitW = "limit_w"
        case marginW = "margin_w"
        case maxUnbalanceA = "max_unbalance_a"
        case enforce = "enforce"
        case boundary = "boundary"
        case inParentMeter = "in_parent_meter"
        case meterWarning = "meter_warning"
        case live = "live"
        case devices = "devices"
        case children = "children"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try c.decode(String.self, forKey: .id)
        self.name = try c.decode(String.self, forKey: .name)
        self.parentId = try c.decodeIfPresent(String.self, forKey: .parentId)
        self.kind = try c.decodeIfPresent(String.self, forKey: .kind) ?? "circuit"
        self.isRoot = try c.decodeIfPresent(Bool.self, forKey: .isRoot) ?? false
        self.fuseAmps = try c.decodeIfPresent(Double.self, forKey: .fuseAmps)
        self.phases = try c.decodeIfPresent(Int.self, forKey: .phases) ?? 3
        self.phase = try c.decodeIfPresent(String.self, forKey: .phase)
        self.limitW = try c.decodeIfPresent(Double.self, forKey: .limitW)
        self.marginW = try c.decodeIfPresent(Double.self, forKey: .marginW) ?? 0.0
        self.maxUnbalanceA = try c.decodeIfPresent(Double.self, forKey: .maxUnbalanceA)
        self.enforce = try c.decodeIfPresent(Bool.self, forKey: .enforce) ?? true
        self.boundary = try c.decodeIfPresent(String.self, forKey: .boundary) ?? "none"
        self.inParentMeter = try c.decodeIfPresent(Bool.self, forKey: .inParentMeter) ?? true
        self.meterWarning = try c.decodeIfPresent(String.self, forKey: .meterWarning)
        self.live = try c.decodeIfPresent(CircuitLive.self, forKey: .live) ?? CircuitLive()
        self.devices = try c.decodeIfPresent([CircuitDevice].self, forKey: .devices) ?? []
        self.children = try c.decodeIfPresent([CircuitNode].self, forKey: .children) ?? []
    }
}

// Models.kt
public struct CircuitEvent: Codable, Equatable, Sendable {
    public var at: String?
    public var deviceId: String?
    public var text: String

    public init(
        at: String? = nil,
        deviceId: String? = nil,
        text: String = ""
    ) {
        self.at = at
        self.deviceId = deviceId
        self.text = text
    }

    enum CodingKeys: String, CodingKey {
        case at = "at"
        case deviceId = "device_id"
        case text = "text"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.at = try c.decodeIfPresent(String.self, forKey: .at)
        self.deviceId = try c.decodeIfPresent(String.self, forKey: .deviceId)
        self.text = try c.decodeIfPresent(String.self, forKey: .text) ?? ""
    }
}

// Models.kt
public struct CircuitTree: Codable, Equatable, Sendable {
    public var root: CircuitNode
    public var events: [CircuitEvent]
    public var updatedAt: String?
    public var ageS: Double?

    public init(
        root: CircuitNode,
        events: [CircuitEvent] = [],
        updatedAt: String? = nil,
        ageS: Double? = nil
    ) {
        self.root = root
        self.events = events
        self.updatedAt = updatedAt
        self.ageS = ageS
    }

    enum CodingKeys: String, CodingKey {
        case root = "root"
        case events = "events"
        case updatedAt = "updated_at"
        case ageS = "age_s"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.root = try c.decode(CircuitNode.self, forKey: .root)
        self.events = try c.decodeIfPresent([CircuitEvent].self, forKey: .events) ?? []
        self.updatedAt = try c.decodeIfPresent(String.self, forKey: .updatedAt)
        self.ageS = try c.decodeIfPresent(Double.self, forKey: .ageS)
    }
}

// Models.kt
public struct BillingSettings: Codable, Equatable, Sendable {
    public var enabled: Bool
    public var rateCt: Double?
    public var title: String
    public var myDriverName: String?
    public var ownOnly: Bool

    public init(
        enabled: Bool = false,
        rateCt: Double? = nil,
        title: String = "Ladeabrechnung",
        myDriverName: String? = nil,
        ownOnly: Bool = false
    ) {
        self.enabled = enabled
        self.rateCt = rateCt
        self.title = title
        self.myDriverName = myDriverName
        self.ownOnly = ownOnly
    }

    enum CodingKeys: String, CodingKey {
        case enabled = "enabled"
        case rateCt = "rate_ct"
        case title = "title"
        case myDriverName = "my_driver_name"
        case ownOnly = "own_only"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.enabled = try c.decodeIfPresent(Bool.self, forKey: .enabled) ?? false
        self.rateCt = try c.decodeIfPresent(Double.self, forKey: .rateCt)
        self.title = try c.decodeIfPresent(String.self, forKey: .title) ?? "Ladeabrechnung"
        self.myDriverName = try c.decodeIfPresent(String.self, forKey: .myDriverName)
        self.ownOnly = try c.decodeIfPresent(Bool.self, forKey: .ownOnly) ?? false
    }
}

// Models.kt
public struct BillingPeriod: Codable, Equatable, Sendable {
    public var start: String
    public var end: String
    public var label: String

    public init(
        start: String,
        end: String,
        label: String
    ) {
        self.start = start
        self.end = end
        self.label = label
    }

    enum CodingKeys: String, CodingKey {
        case start = "start"
        case end = "end"
        case label = "label"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.start = try c.decode(String.self, forKey: .start)
        self.end = try c.decode(String.self, forKey: .end)
        self.label = try c.decode(String.self, forKey: .label)
    }
}

// Models.kt
public struct BillingTotals: Codable, Equatable, Sendable {
    public var id: String?
    public var name: String
    public var sessions: Int
    public var energyKwh: Double
    public var pvKwh: Double
    public var gridKwh: Double
    public var costEur: Double?
    public var amountEur: Double?
    public var costEstimated: Bool
    public var unpricedKwh: Double
    public var pvShare: Double?
    public var avgCtKwh: Double?

    public init(
        id: String? = nil,
        name: String = "Gesamt",
        sessions: Int = 0,
        energyKwh: Double = 0.0,
        pvKwh: Double = 0.0,
        gridKwh: Double = 0.0,
        costEur: Double? = nil,
        amountEur: Double? = nil,
        costEstimated: Bool = false,
        unpricedKwh: Double = 0.0,
        pvShare: Double? = nil,
        avgCtKwh: Double? = nil
    ) {
        self.id = id
        self.name = name
        self.sessions = sessions
        self.energyKwh = energyKwh
        self.pvKwh = pvKwh
        self.gridKwh = gridKwh
        self.costEur = costEur
        self.amountEur = amountEur
        self.costEstimated = costEstimated
        self.unpricedKwh = unpricedKwh
        self.pvShare = pvShare
        self.avgCtKwh = avgCtKwh
    }

    enum CodingKeys: String, CodingKey {
        case id = "id"
        case name = "name"
        case sessions = "sessions"
        case energyKwh = "energy_kwh"
        case pvKwh = "pv_kwh"
        case gridKwh = "grid_kwh"
        case costEur = "cost_eur"
        case amountEur = "amount_eur"
        case costEstimated = "cost_estimated"
        case unpricedKwh = "unpriced_kwh"
        case pvShare = "pv_share"
        case avgCtKwh = "avg_ct_kwh"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try c.decodeIfPresent(String.self, forKey: .id)
        self.name = try c.decodeIfPresent(String.self, forKey: .name) ?? "Gesamt"
        self.sessions = try c.decodeIfPresent(Int.self, forKey: .sessions) ?? 0
        self.energyKwh = try c.decodeIfPresent(Double.self, forKey: .energyKwh) ?? 0.0
        self.pvKwh = try c.decodeIfPresent(Double.self, forKey: .pvKwh) ?? 0.0
        self.gridKwh = try c.decodeIfPresent(Double.self, forKey: .gridKwh) ?? 0.0
        self.costEur = try c.decodeIfPresent(Double.self, forKey: .costEur)
        self.amountEur = try c.decodeIfPresent(Double.self, forKey: .amountEur)
        self.costEstimated = try c.decodeIfPresent(Bool.self, forKey: .costEstimated) ?? false
        self.unpricedKwh = try c.decodeIfPresent(Double.self, forKey: .unpricedKwh) ?? 0.0
        self.pvShare = try c.decodeIfPresent(Double.self, forKey: .pvShare)
        self.avgCtKwh = try c.decodeIfPresent(Double.self, forKey: .avgCtKwh)
    }
}

// Models.kt
public struct BillingSession: Codable, Equatable, Sendable {
    public var id: String
    public var startedAt: String
    public var endedAt: String?
    public var running: Bool
    public var wallboxName: String?
    public var vehicleName: String?
    public var driverName: String?
    public var driverLabel: String?
    public var costCenter: String?
    public var energyKwh: Double?
    public var pvKwh: Double?
    public var costEur: Double?
    public var costEstimated: Bool
    public var amountEur: Double?

    public init(
        id: String,
        startedAt: String,
        endedAt: String? = nil,
        running: Bool = false,
        wallboxName: String? = nil,
        vehicleName: String? = nil,
        driverName: String? = nil,
        driverLabel: String? = nil,
        costCenter: String? = nil,
        energyKwh: Double? = nil,
        pvKwh: Double? = nil,
        costEur: Double? = nil,
        costEstimated: Bool = false,
        amountEur: Double? = nil
    ) {
        self.id = id
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.running = running
        self.wallboxName = wallboxName
        self.vehicleName = vehicleName
        self.driverName = driverName
        self.driverLabel = driverLabel
        self.costCenter = costCenter
        self.energyKwh = energyKwh
        self.pvKwh = pvKwh
        self.costEur = costEur
        self.costEstimated = costEstimated
        self.amountEur = amountEur
    }

    enum CodingKeys: String, CodingKey {
        case id = "id"
        case startedAt = "started_at"
        case endedAt = "ended_at"
        case running = "running"
        case wallboxName = "wallbox_name"
        case vehicleName = "vehicle_name"
        case driverName = "driver_name"
        case driverLabel = "driver_label"
        case costCenter = "cost_center"
        case energyKwh = "energy_kwh"
        case pvKwh = "pv_kwh"
        case costEur = "cost_eur"
        case costEstimated = "cost_estimated"
        case amountEur = "amount_eur"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try c.decode(String.self, forKey: .id)
        self.startedAt = try c.decode(String.self, forKey: .startedAt)
        self.endedAt = try c.decodeIfPresent(String.self, forKey: .endedAt)
        self.running = try c.decodeIfPresent(Bool.self, forKey: .running) ?? false
        self.wallboxName = try c.decodeIfPresent(String.self, forKey: .wallboxName)
        self.vehicleName = try c.decodeIfPresent(String.self, forKey: .vehicleName)
        self.driverName = try c.decodeIfPresent(String.self, forKey: .driverName)
        self.driverLabel = try c.decodeIfPresent(String.self, forKey: .driverLabel)
        self.costCenter = try c.decodeIfPresent(String.self, forKey: .costCenter)
        self.energyKwh = try c.decodeIfPresent(Double.self, forKey: .energyKwh)
        self.pvKwh = try c.decodeIfPresent(Double.self, forKey: .pvKwh)
        self.costEur = try c.decodeIfPresent(Double.self, forKey: .costEur)
        self.costEstimated = try c.decodeIfPresent(Bool.self, forKey: .costEstimated) ?? false
        self.amountEur = try c.decodeIfPresent(Double.self, forKey: .amountEur)
    }
}

// Models.kt
public struct BillingReport: Codable, Equatable, Sendable {
    public var period: BillingPeriod
    public var groupBy: String
    public var groupLabel: String
    public var rateCt: Double?
    public var totals: BillingTotals
    public var groups: [BillingTotals]
    public var sessions: [BillingSession]

    public init(
        period: BillingPeriod,
        groupBy: String,
        groupLabel: String,
        rateCt: Double? = nil,
        totals: BillingTotals,
        groups: [BillingTotals] = [],
        sessions: [BillingSession] = []
    ) {
        self.period = period
        self.groupBy = groupBy
        self.groupLabel = groupLabel
        self.rateCt = rateCt
        self.totals = totals
        self.groups = groups
        self.sessions = sessions
    }

    enum CodingKeys: String, CodingKey {
        case period = "period"
        case groupBy = "group_by"
        case groupLabel = "group_label"
        case rateCt = "rate_ct"
        case totals = "totals"
        case groups = "groups"
        case sessions = "sessions"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.period = try c.decode(BillingPeriod.self, forKey: .period)
        self.groupBy = try c.decode(String.self, forKey: .groupBy)
        self.groupLabel = try c.decode(String.self, forKey: .groupLabel)
        self.rateCt = try c.decodeIfPresent(Double.self, forKey: .rateCt)
        self.totals = try c.decode(BillingTotals.self, forKey: .totals)
        self.groups = try c.decodeIfPresent([BillingTotals].self, forKey: .groups) ?? []
        self.sessions = try c.decodeIfPresent([BillingSession].self, forKey: .sessions) ?? []
    }
}

// Models.kt
public struct Feature: Codable, Equatable, Sendable {
    public var id: String
    public var label: String
    public var group: String
    public var description: String
    public var allowed: Bool
    public var enabled: Bool
    public var restartRequired: Bool
    public var lockedReason: String?

    public init(
        id: String,
        label: String? = nil,
        group: String = "integration",
        description: String = "",
        allowed: Bool = true,
        enabled: Bool = false,
        restartRequired: Bool = false,
        lockedReason: String? = nil
    ) {
        self.id = id
        self.label = label ?? id
        self.group = group
        self.description = description
        self.allowed = allowed
        self.enabled = enabled
        self.restartRequired = restartRequired
        self.lockedReason = lockedReason
    }

    enum CodingKeys: String, CodingKey {
        case id = "id"
        case label = "label"
        case group = "group"
        case description = "description"
        case allowed = "allowed"
        case enabled = "enabled"
        case restartRequired = "restart_required"
        case lockedReason = "locked_reason"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try c.decode(String.self, forKey: .id)
        self.label = try c.decodeIfPresent(String.self, forKey: .label) ?? id
        self.group = try c.decodeIfPresent(String.self, forKey: .group) ?? "integration"
        self.description = try c.decodeIfPresent(String.self, forKey: .description) ?? ""
        self.allowed = try c.decodeIfPresent(Bool.self, forKey: .allowed) ?? true
        self.enabled = try c.decodeIfPresent(Bool.self, forKey: .enabled) ?? false
        self.restartRequired = try c.decodeIfPresent(Bool.self, forKey: .restartRequired) ?? false
        self.lockedReason = try c.decodeIfPresent(String.self, forKey: .lockedReason)
    }
}

// Models.kt
public struct Features: Codable, Equatable, Sendable {
    public var features: [Feature]
    public var active: [String]

    public init(features: [Feature] = [], active: [String] = []) {
        self.features = features
        self.active = active
    }

    enum CodingKeys: String, CodingKey {
        case features = "features"
        case active = "active"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.features = try c.decodeIfPresent([Feature].self, forKey: .features) ?? []
        self.active = try c.decodeIfPresent([String].self, forKey: .active) ?? []
    }
}

// Models.kt
public struct FeatureToggle: Codable, Equatable, Sendable {
    public var enabled: Bool

    public init(enabled: Bool) {
        self.enabled = enabled
    }

    enum CodingKeys: String, CodingKey {
        case enabled = "enabled"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.enabled = try c.decode(Bool.self, forKey: .enabled)
    }
}

// Heating.kt
public struct HeatingConfigured: Codable, Equatable, Sendable {
    public var configured: Bool

    public init(configured: Bool = false) {
        self.configured = configured
    }

    enum CodingKeys: String, CodingKey {
        case configured = "configured"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.configured = try c.decodeIfPresent(Bool.self, forKey: .configured) ?? false
    }
}

// Heating.kt
public struct HeatingOverview: Codable, Equatable, Sendable {
    public var configured: Bool
    public var heatpumps: [HeatEntry]
    public var waterHeaters: [HeatEntry]
    public var outdoor: [HeatEntry]
    public var irradiance: [HeatEntry]
    public var generatedAt: String?

    public init(
        configured: Bool = false,
        heatpumps: [HeatEntry] = [],
        waterHeaters: [HeatEntry] = [],
        outdoor: [HeatEntry] = [],
        irradiance: [HeatEntry] = [],
        generatedAt: String? = nil
    ) {
        self.configured = configured
        self.heatpumps = heatpumps
        self.waterHeaters = waterHeaters
        self.outdoor = outdoor
        self.irradiance = irradiance
        self.generatedAt = generatedAt
    }

    enum CodingKeys: String, CodingKey {
        case configured = "configured"
        case heatpumps = "heatpumps"
        case waterHeaters = "water_heaters"
        case outdoor = "outdoor"
        case irradiance = "irradiance"
        case generatedAt = "generated_at"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.configured = try c.decodeIfPresent(Bool.self, forKey: .configured) ?? false
        self.heatpumps = try c.decodeIfPresent([HeatEntry].self, forKey: .heatpumps) ?? []
        self.waterHeaters = try c.decodeIfPresent([HeatEntry].self, forKey: .waterHeaters) ?? []
        self.outdoor = try c.decodeIfPresent([HeatEntry].self, forKey: .outdoor) ?? []
        self.irradiance = try c.decodeIfPresent([HeatEntry].self, forKey: .irradiance) ?? []
        self.generatedAt = try c.decodeIfPresent(String.self, forKey: .generatedAt)
    }
}

// Heating.kt
public struct HeatEntry: Codable, Equatable, Sendable {
    public var deviceId: String
    public var name: String
    public var role: String?
    public var vendor: String?
    public var online: Bool
    public var value: Double?
    public var unit: String?
    public var error: String?
    public var model: String?
    public var thermalW: Double?
    public var cop: Double?
    public var energyTodayKwh: Double?
    public var energy7dKwh: Double?
    public var devicePowerW: Double?
    public var deviceEnergyTodayKwh: Double?
    public var heatTodayKwh: Double?
    public var heat7dKwh: Double?
    public var workFactorToday: Double?
    public var workFactor7d: Double?
    public var powerSource: PowerSourceState?
    public var operatingMode: String?
    public var operatingProgram: String?
    public var compressorActive: Bool?
    public var defrosting: Bool?
    public var demand: HeatDemand?
    public var min24h: Double?
    public var max24h: Double?

    public init(
        deviceId: String,
        name: String,
        role: String? = nil,
        vendor: String? = nil,
        online: Bool = false,
        value: Double? = nil,
        unit: String? = nil,
        error: String? = nil,
        model: String? = nil,
        thermalW: Double? = nil,
        cop: Double? = nil,
        energyTodayKwh: Double? = nil,
        energy7dKwh: Double? = nil,
        devicePowerW: Double? = nil,
        deviceEnergyTodayKwh: Double? = nil,
        heatTodayKwh: Double? = nil,
        heat7dKwh: Double? = nil,
        workFactorToday: Double? = nil,
        workFactor7d: Double? = nil,
        powerSource: PowerSourceState? = nil,
        operatingMode: String? = nil,
        operatingProgram: String? = nil,
        compressorActive: Bool? = nil,
        defrosting: Bool? = nil,
        demand: HeatDemand? = nil,
        min24h: Double? = nil,
        max24h: Double? = nil
    ) {
        self.deviceId = deviceId
        self.name = name
        self.role = role
        self.vendor = vendor
        self.online = online
        self.value = value
        self.unit = unit
        self.error = error
        self.model = model
        self.thermalW = thermalW
        self.cop = cop
        self.energyTodayKwh = energyTodayKwh
        self.energy7dKwh = energy7dKwh
        self.devicePowerW = devicePowerW
        self.deviceEnergyTodayKwh = deviceEnergyTodayKwh
        self.heatTodayKwh = heatTodayKwh
        self.heat7dKwh = heat7dKwh
        self.workFactorToday = workFactorToday
        self.workFactor7d = workFactor7d
        self.powerSource = powerSource
        self.operatingMode = operatingMode
        self.operatingProgram = operatingProgram
        self.compressorActive = compressorActive
        self.defrosting = defrosting
        self.demand = demand
        self.min24h = min24h
        self.max24h = max24h
    }

    enum CodingKeys: String, CodingKey {
        case deviceId = "device_id"
        case name = "name"
        case role = "role"
        case vendor = "vendor"
        case online = "online"
        case value = "value"
        case unit = "unit"
        case error = "error"
        case model = "model"
        case thermalW = "thermal_w"
        case cop = "cop"
        case energyTodayKwh = "energy_today_kwh"
        case energy7dKwh = "energy_7d_kwh"
        case devicePowerW = "device_power_w"
        case deviceEnergyTodayKwh = "device_energy_today_kwh"
        case heatTodayKwh = "heat_today_kwh"
        case heat7dKwh = "heat_7d_kwh"
        case workFactorToday = "work_factor_today"
        case workFactor7d = "work_factor_7d"
        case powerSource = "power_source"
        case operatingMode = "operating_mode"
        case operatingProgram = "operating_program"
        case compressorActive = "compressor_active"
        case defrosting = "defrosting"
        case demand = "demand"
        case min24h = "min_24h"
        case max24h = "max_24h"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.deviceId = try c.decode(String.self, forKey: .deviceId)
        self.name = try c.decode(String.self, forKey: .name)
        self.role = try c.decodeIfPresent(String.self, forKey: .role)
        self.vendor = try c.decodeIfPresent(String.self, forKey: .vendor)
        self.online = try c.decodeIfPresent(Bool.self, forKey: .online) ?? false
        self.value = try c.decodeIfPresent(Double.self, forKey: .value)
        self.unit = try c.decodeIfPresent(String.self, forKey: .unit)
        self.error = try c.decodeIfPresent(String.self, forKey: .error)
        self.model = try c.decodeIfPresent(String.self, forKey: .model)
        self.thermalW = try c.decodeIfPresent(Double.self, forKey: .thermalW)
        self.cop = try c.decodeIfPresent(Double.self, forKey: .cop)
        self.energyTodayKwh = try c.decodeIfPresent(Double.self, forKey: .energyTodayKwh)
        self.energy7dKwh = try c.decodeIfPresent(Double.self, forKey: .energy7dKwh)
        self.devicePowerW = try c.decodeIfPresent(Double.self, forKey: .devicePowerW)
        self.deviceEnergyTodayKwh = try c.decodeIfPresent(Double.self, forKey: .deviceEnergyTodayKwh)
        self.heatTodayKwh = try c.decodeIfPresent(Double.self, forKey: .heatTodayKwh)
        self.heat7dKwh = try c.decodeIfPresent(Double.self, forKey: .heat7dKwh)
        self.workFactorToday = try c.decodeIfPresent(Double.self, forKey: .workFactorToday)
        self.workFactor7d = try c.decodeIfPresent(Double.self, forKey: .workFactor7d)
        self.powerSource = try c.decodeIfPresent(PowerSourceState.self, forKey: .powerSource)
        self.operatingMode = try c.decodeIfPresent(String.self, forKey: .operatingMode)
        self.operatingProgram = try c.decodeIfPresent(String.self, forKey: .operatingProgram)
        self.compressorActive = try c.decodeIfPresent(Bool.self, forKey: .compressorActive)
        self.defrosting = try c.decodeIfPresent(Bool.self, forKey: .defrosting)
        self.demand = try c.decodeIfPresent(HeatDemand.self, forKey: .demand)
        self.min24h = try c.decodeIfPresent(Double.self, forKey: .min24h)
        self.max24h = try c.decodeIfPresent(Double.self, forKey: .max24h)
    }
}

// Heating.kt
public struct PowerSourceState: Codable, Equatable, Sendable {
    public var value: Double?
    public var label: String
    public var parts: [PowerPart]
    public var error: String?

    public init(
        value: Double? = nil,
        label: String = "",
        parts: [PowerPart] = [],
        error: String? = nil
    ) {
        self.value = value
        self.label = label
        self.parts = parts
        self.error = error
    }

    enum CodingKeys: String, CodingKey {
        case value = "value"
        case label = "label"
        case parts = "parts"
        case error = "error"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.value = try c.decodeIfPresent(Double.self, forKey: .value)
        self.label = try c.decodeIfPresent(String.self, forKey: .label) ?? ""
        self.parts = try c.decodeIfPresent([PowerPart].self, forKey: .parts) ?? []
        self.error = try c.decodeIfPresent(String.self, forKey: .error)
    }
}

// Heating.kt
public struct PowerPart: Codable, Equatable, Sendable {
    public var deviceId: String
    public var name: String
    public var key: String
    public var sign: Int
    public var value: Double?
    public var error: String?

    public init(
        deviceId: String,
        name: String = "",
        key: String = "",
        sign: Int = 1,
        value: Double? = nil,
        error: String? = nil
    ) {
        self.deviceId = deviceId
        self.name = name
        self.key = key
        self.sign = sign
        self.value = value
        self.error = error
    }

    enum CodingKeys: String, CodingKey {
        case deviceId = "device_id"
        case name = "name"
        case key = "key"
        case sign = "sign"
        case value = "value"
        case error = "error"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.deviceId = try c.decode(String.self, forKey: .deviceId)
        self.name = try c.decodeIfPresent(String.self, forKey: .name) ?? ""
        self.key = try c.decodeIfPresent(String.self, forKey: .key) ?? ""
        self.sign = try c.decodeIfPresent(Int.self, forKey: .sign) ?? 1
        self.value = try c.decodeIfPresent(Double.self, forKey: .value)
        self.error = try c.decodeIfPresent(String.self, forKey: .error)
    }
}

// Heating.kt
public struct HeatDemand: Codable, Equatable, Sendable {
    public var state: String?
    public var label: String?
    public var room: DemandPart?
    public var dhw: DemandPart?

    public init(
        state: String? = nil,
        label: String? = nil,
        room: DemandPart? = nil,
        dhw: DemandPart? = nil
    ) {
        self.state = state
        self.label = label
        self.room = room
        self.dhw = dhw
    }

    enum CodingKeys: String, CodingKey {
        case state = "state"
        case label = "label"
        case room = "room"
        case dhw = "dhw"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.state = try c.decodeIfPresent(String.self, forKey: .state)
        self.label = try c.decodeIfPresent(String.self, forKey: .label)
        self.room = try c.decodeIfPresent(DemandPart.self, forKey: .room)
        self.dhw = try c.decodeIfPresent(DemandPart.self, forKey: .dhw)
    }
}

// Heating.kt
public struct DemandPart: Codable, Equatable, Sendable {
    public var actual: Double?
    public var target: Double?
    public var delta: Double?
    public var band: String?

    public init(
        actual: Double? = nil,
        target: Double? = nil,
        delta: Double? = nil,
        band: String? = nil
    ) {
        self.actual = actual
        self.target = target
        self.delta = delta
        self.band = band
    }

    enum CodingKeys: String, CodingKey {
        case actual = "actual"
        case target = "target"
        case delta = "delta"
        case band = "band"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.actual = try c.decodeIfPresent(Double.self, forKey: .actual)
        self.target = try c.decodeIfPresent(Double.self, forKey: .target)
        self.delta = try c.decodeIfPresent(Double.self, forKey: .delta)
        self.band = try c.decodeIfPresent(String.self, forKey: .band)
    }
}

// Heating.kt
public struct SourceDevices: Codable, Equatable, Sendable {
    public var devices: [SourceDevice]

    public init(devices: [SourceDevice] = []) {
        self.devices = devices
    }

    enum CodingKeys: String, CodingKey {
        case devices = "devices"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.devices = try c.decodeIfPresent([SourceDevice].self, forKey: .devices) ?? []
    }
}

// Heating.kt
public struct SourceDevice: Codable, Equatable, Sendable {
    public var deviceId: String
    public var name: String
    public var vendor: String
    public var fields: [String: Double]
    public var error: String?

    public init(
        deviceId: String,
        name: String,
        vendor: String = "",
        fields: [String: Double] = [:],
        error: String? = nil
    ) {
        self.deviceId = deviceId
        self.name = name
        self.vendor = vendor
        self.fields = fields
        self.error = error
    }

    enum CodingKeys: String, CodingKey {
        case deviceId = "device_id"
        case name = "name"
        case vendor = "vendor"
        case fields = "fields"
        case error = "error"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.deviceId = try c.decode(String.self, forKey: .deviceId)
        self.name = try c.decode(String.self, forKey: .name)
        self.vendor = try c.decodeIfPresent(String.self, forKey: .vendor) ?? ""
        self.fields = try c.decodeIfPresent([String: Double].self, forKey: .fields) ?? [:]
        self.error = try c.decodeIfPresent(String.self, forKey: .error)
    }
}

// Heating.kt
public struct HeatDeviceConfig: Codable, Equatable, Sendable {
    public var id: String
    public var name: String
    public var heatSources: JSONObject?

    public init(
        id: String,
        name: String,
        heatSources: JSONObject? = nil
    ) {
        self.id = id
        self.name = name
        self.heatSources = heatSources
    }

    enum CodingKeys: String, CodingKey {
        case id = "id"
        case name = "name"
        case heatSources = "heat_sources"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try c.decode(String.self, forKey: .id)
        self.name = try c.decode(String.self, forKey: .name)
        self.heatSources = try c.decodeIfPresent(JSONObject.self, forKey: .heatSources)
    }
}

// Departures.kt
public struct DeparturePlan: Codable, Equatable, Sendable {
    public var departureId: String
    public var vehicleId: String
    public var vehicleName: String?
    public var departureAt: String
    public var targetSoc: Double
    public var phase: String
    public var soc: Double?
    public var batteryKwh: Double?
    public var batteryAssumed: Bool
    public var needKwh: Double
    public var powerKw: Double
    public var durationMin: Int
    public var latestStart: String
    public var pvUntilSoc: Double
    public var pvCapReached: Bool
    public var via: String
    public var gridNow: Bool
    public var windows: [DepartureWindow]
    public var priceCtKwh: Double?
    public var octopusTarget: OctopusTargetOut?
    public var label: String?
    public var reason: String
    public var pvExpectedKwh: Double?
    public var early: Bool

    public init(
        departureId: String = "",
        vehicleId: String = "",
        vehicleName: String? = nil,
        departureAt: String = "",
        targetSoc: Double = 80.0,
        phase: String = "hold",
        soc: Double? = nil,
        batteryKwh: Double? = nil,
        batteryAssumed: Bool = false,
        needKwh: Double = 0.0,
        powerKw: Double = 0.0,
        durationMin: Int = 0,
        latestStart: String = "",
        pvUntilSoc: Double = 100.0,
        pvCapReached: Bool = false,
        via: String = "ems",
        gridNow: Bool = false,
        windows: [DepartureWindow] = [],
        priceCtKwh: Double? = nil,
        octopusTarget: OctopusTargetOut? = nil,
        label: String? = nil,
        reason: String = "",
        pvExpectedKwh: Double? = nil,
        early: Bool = false
    ) {
        self.departureId = departureId
        self.vehicleId = vehicleId
        self.vehicleName = vehicleName
        self.departureAt = departureAt
        self.targetSoc = targetSoc
        self.phase = phase
        self.soc = soc
        self.batteryKwh = batteryKwh
        self.batteryAssumed = batteryAssumed
        self.needKwh = needKwh
        self.powerKw = powerKw
        self.durationMin = durationMin
        self.latestStart = latestStart
        self.pvUntilSoc = pvUntilSoc
        self.pvCapReached = pvCapReached
        self.via = via
        self.gridNow = gridNow
        self.windows = windows
        self.priceCtKwh = priceCtKwh
        self.octopusTarget = octopusTarget
        self.label = label
        self.reason = reason
        self.pvExpectedKwh = pvExpectedKwh
        self.early = early
    }

    enum CodingKeys: String, CodingKey {
        case departureId = "departure_id"
        case vehicleId = "vehicle_id"
        case vehicleName = "vehicle_name"
        case departureAt = "departure_at"
        case targetSoc = "target_soc"
        case phase = "phase"
        case soc = "soc"
        case batteryKwh = "battery_kwh"
        case batteryAssumed = "battery_assumed"
        case needKwh = "need_kwh"
        case powerKw = "power_kw"
        case durationMin = "duration_min"
        case latestStart = "latest_start"
        case pvUntilSoc = "pv_until_soc"
        case pvCapReached = "pv_cap_reached"
        case via = "via"
        case gridNow = "grid_now"
        case windows = "windows"
        case priceCtKwh = "price_ct_kwh"
        case octopusTarget = "octopus_target"
        case label = "label"
        case reason = "reason"
        case pvExpectedKwh = "pv_expected_kwh"
        case early = "early"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.departureId = try c.decodeIfPresent(String.self, forKey: .departureId) ?? ""
        self.vehicleId = try c.decodeIfPresent(String.self, forKey: .vehicleId) ?? ""
        self.vehicleName = try c.decodeIfPresent(String.self, forKey: .vehicleName)
        self.departureAt = try c.decodeIfPresent(String.self, forKey: .departureAt) ?? ""
        self.targetSoc = try c.decodeIfPresent(Double.self, forKey: .targetSoc) ?? 80.0
        self.phase = try c.decodeIfPresent(String.self, forKey: .phase) ?? "hold"
        self.soc = try c.decodeIfPresent(Double.self, forKey: .soc)
        self.batteryKwh = try c.decodeIfPresent(Double.self, forKey: .batteryKwh)
        self.batteryAssumed = try c.decodeIfPresent(Bool.self, forKey: .batteryAssumed) ?? false
        self.needKwh = try c.decodeIfPresent(Double.self, forKey: .needKwh) ?? 0.0
        self.powerKw = try c.decodeIfPresent(Double.self, forKey: .powerKw) ?? 0.0
        self.durationMin = try c.decodeIfPresent(Int.self, forKey: .durationMin) ?? 0
        self.latestStart = try c.decodeIfPresent(String.self, forKey: .latestStart) ?? ""
        self.pvUntilSoc = try c.decodeIfPresent(Double.self, forKey: .pvUntilSoc) ?? 100.0
        self.pvCapReached = try c.decodeIfPresent(Bool.self, forKey: .pvCapReached) ?? false
        self.via = try c.decodeIfPresent(String.self, forKey: .via) ?? "ems"
        self.gridNow = try c.decodeIfPresent(Bool.self, forKey: .gridNow) ?? false
        self.windows = try c.decodeIfPresent([DepartureWindow].self, forKey: .windows) ?? []
        self.priceCtKwh = try c.decodeIfPresent(Double.self, forKey: .priceCtKwh)
        self.octopusTarget = try c.decodeIfPresent(OctopusTargetOut.self, forKey: .octopusTarget)
        self.label = try c.decodeIfPresent(String.self, forKey: .label)
        self.reason = try c.decodeIfPresent(String.self, forKey: .reason) ?? ""
        self.pvExpectedKwh = try c.decodeIfPresent(Double.self, forKey: .pvExpectedKwh)
        self.early = try c.decodeIfPresent(Bool.self, forKey: .early) ?? false
    }
}

// Departures.kt
public struct DepartureWindow: Codable, Equatable, Sendable {
    public var start: String
    public var end: String

    public init(start: String, end: String) {
        self.start = start
        self.end = end
    }

    enum CodingKeys: String, CodingKey {
        case start = "start"
        case end = "end"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.start = try c.decode(String.self, forKey: .start)
        self.end = try c.decode(String.self, forKey: .end)
    }
}

// Departures.kt
public struct OctopusTargetOut: Codable, Equatable, Sendable {
    public var soc: Double
    public var time: String

    public init(soc: Double, time: String) {
        self.soc = soc
        self.time = time
    }

    enum CodingKeys: String, CodingKey {
        case soc = "soc"
        case time = "time"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.soc = try c.decode(Double.self, forKey: .soc)
        self.time = try c.decode(String.self, forKey: .time)
    }
}

// Departures.kt
public struct Departure: Codable, Equatable, Sendable {
    public var id: String
    public var vehicleId: String
    public var vehicleName: String?
    public var kind: String
    public var at: String?
    public var weekdays: [Int]
    public var time: String?
    public var targetSoc: Double
    public var enabled: Bool
    public var label: String?
    public var nextAt: String?

    public init(
        id: String,
        vehicleId: String,
        vehicleName: String? = nil,
        kind: String = "weekly",
        at: String? = nil,
        weekdays: [Int] = [],
        time: String? = nil,
        targetSoc: Double = 80.0,
        enabled: Bool = true,
        label: String? = nil,
        nextAt: String? = nil
    ) {
        self.id = id
        self.vehicleId = vehicleId
        self.vehicleName = vehicleName
        self.kind = kind
        self.at = at
        self.weekdays = weekdays
        self.time = time
        self.targetSoc = targetSoc
        self.enabled = enabled
        self.label = label
        self.nextAt = nextAt
    }

    enum CodingKeys: String, CodingKey {
        case id = "id"
        case vehicleId = "vehicle_id"
        case vehicleName = "vehicle_name"
        case kind = "kind"
        case at = "at"
        case weekdays = "weekdays"
        case time = "time"
        case targetSoc = "target_soc"
        case enabled = "enabled"
        case label = "label"
        case nextAt = "next_at"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try c.decode(String.self, forKey: .id)
        self.vehicleId = try c.decode(String.self, forKey: .vehicleId)
        self.vehicleName = try c.decodeIfPresent(String.self, forKey: .vehicleName)
        self.kind = try c.decodeIfPresent(String.self, forKey: .kind) ?? "weekly"
        self.at = try c.decodeIfPresent(String.self, forKey: .at)
        self.weekdays = try c.decodeIfPresent([Int].self, forKey: .weekdays) ?? []
        self.time = try c.decodeIfPresent(String.self, forKey: .time)
        self.targetSoc = try c.decodeIfPresent(Double.self, forKey: .targetSoc) ?? 80.0
        self.enabled = try c.decodeIfPresent(Bool.self, forKey: .enabled) ?? true
        self.label = try c.decodeIfPresent(String.self, forKey: .label)
        self.nextAt = try c.decodeIfPresent(String.self, forKey: .nextAt)
    }
}

// Departures.kt
public struct DepartureConfig: Codable, Equatable, Sendable {
    public var bufferMin: Int
    public var safetyFactor: Double
    public var holdMode: String
    public var careSoc: Double?
    public var efficiency: Double
    public var careWindowH: Double

    public init(
        bufferMin: Int = 60,
        safetyFactor: Double = 1.2,
        holdMode: String = "pv",
        careSoc: Double? = 80.0,
        efficiency: Double = 0.9,
        careWindowH: Double = 3.0
    ) {
        self.bufferMin = bufferMin
        self.safetyFactor = safetyFactor
        self.holdMode = holdMode
        self.careSoc = careSoc
        self.efficiency = efficiency
        self.careWindowH = careWindowH
    }

    enum CodingKeys: String, CodingKey {
        case bufferMin = "buffer_min"
        case safetyFactor = "safety_factor"
        case holdMode = "hold_mode"
        case careSoc = "care_soc"
        case efficiency = "efficiency"
        case careWindowH = "care_window_h"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.bufferMin = try c.decodeIfPresent(Int.self, forKey: .bufferMin) ?? 60
        self.safetyFactor = try c.decodeIfPresent(Double.self, forKey: .safetyFactor) ?? 1.2
        self.holdMode = try c.decodeIfPresent(String.self, forKey: .holdMode) ?? "pv"
        self.careSoc = try c.contains(.careSoc) ? c.decodeIfPresent(Double.self, forKey: .careSoc) : 80.0
        self.efficiency = try c.decodeIfPresent(Double.self, forKey: .efficiency) ?? 0.9
        self.careWindowH = try c.decodeIfPresent(Double.self, forKey: .careWindowH) ?? 3.0
    }
}

// Departures.kt
public struct DepartureVehicle: Codable, Equatable, Sendable {
    public var vehicleId: String
    public var vehicleName: String
    public var nextAt: String?
    public var nextDepartureId: String?
    public var nextTargetSoc: Double?
    public var wallboxId: String?
    public var wallboxName: String?
    public var plan: DeparturePlan?

    public init(
        vehicleId: String,
        vehicleName: String,
        nextAt: String? = nil,
        nextDepartureId: String? = nil,
        nextTargetSoc: Double? = nil,
        wallboxId: String? = nil,
        wallboxName: String? = nil,
        plan: DeparturePlan? = nil
    ) {
        self.vehicleId = vehicleId
        self.vehicleName = vehicleName
        self.nextAt = nextAt
        self.nextDepartureId = nextDepartureId
        self.nextTargetSoc = nextTargetSoc
        self.wallboxId = wallboxId
        self.wallboxName = wallboxName
        self.plan = plan
    }

    enum CodingKeys: String, CodingKey {
        case vehicleId = "vehicle_id"
        case vehicleName = "vehicle_name"
        case nextAt = "next_at"
        case nextDepartureId = "next_departure_id"
        case nextTargetSoc = "next_target_soc"
        case wallboxId = "wallbox_id"
        case wallboxName = "wallbox_name"
        case plan = "plan"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.vehicleId = try c.decode(String.self, forKey: .vehicleId)
        self.vehicleName = try c.decode(String.self, forKey: .vehicleName)
        self.nextAt = try c.decodeIfPresent(String.self, forKey: .nextAt)
        self.nextDepartureId = try c.decodeIfPresent(String.self, forKey: .nextDepartureId)
        self.nextTargetSoc = try c.decodeIfPresent(Double.self, forKey: .nextTargetSoc)
        self.wallboxId = try c.decodeIfPresent(String.self, forKey: .wallboxId)
        self.wallboxName = try c.decodeIfPresent(String.self, forKey: .wallboxName)
        self.plan = try c.decodeIfPresent(DeparturePlan.self, forKey: .plan)
    }
}

// Departures.kt
public struct DeparturesOverview: Codable, Equatable, Sendable {
    public var config: DepartureConfig
    public var items: [Departure]
    public var vehicles: [DepartureVehicle]

    public init(
        config: DepartureConfig = DepartureConfig(),
        items: [Departure] = [],
        vehicles: [DepartureVehicle] = []
    ) {
        self.config = config
        self.items = items
        self.vehicles = vehicles
    }

    enum CodingKeys: String, CodingKey {
        case config = "config"
        case items = "items"
        case vehicles = "vehicles"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.config = try c.decodeIfPresent(DepartureConfig.self, forKey: .config) ?? DepartureConfig()
        self.items = try c.decodeIfPresent([Departure].self, forKey: .items) ?? []
        self.vehicles = try c.decodeIfPresent([DepartureVehicle].self, forKey: .vehicles) ?? []
    }
}

// Departures.kt
public struct DepartureIn: Codable, Equatable, Sendable {
    public var vehicleId: String
    public var kind: String
    public var at: String?
    public var weekdays: [Int]?
    public var time: String?
    public var targetSoc: Double
    public var enabled: Bool
    public var label: String?

    public init(
        vehicleId: String,
        kind: String,
        at: String? = nil,
        weekdays: [Int]? = nil,
        time: String? = nil,
        targetSoc: Double,
        enabled: Bool = true,
        label: String? = nil
    ) {
        self.vehicleId = vehicleId
        self.kind = kind
        self.at = at
        self.weekdays = weekdays
        self.time = time
        self.targetSoc = targetSoc
        self.enabled = enabled
        self.label = label
    }

    enum CodingKeys: String, CodingKey {
        case vehicleId = "vehicle_id"
        case kind = "kind"
        case at = "at"
        case weekdays = "weekdays"
        case time = "time"
        case targetSoc = "target_soc"
        case enabled = "enabled"
        case label = "label"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.vehicleId = try c.decode(String.self, forKey: .vehicleId)
        self.kind = try c.decode(String.self, forKey: .kind)
        self.at = try c.decodeIfPresent(String.self, forKey: .at)
        self.weekdays = try c.decodeIfPresent([Int].self, forKey: .weekdays)
        self.time = try c.decodeIfPresent(String.self, forKey: .time)
        self.targetSoc = try c.decode(Double.self, forKey: .targetSoc)
        self.enabled = try c.decodeIfPresent(Bool.self, forKey: .enabled) ?? true
        self.label = try c.decodeIfPresent(String.self, forKey: .label)
    }
}

// Grid14a.kt
public struct Grid14aSource: Codable, Equatable, Sendable {
    public var type: String
    public var label: String
    public var configured: Bool
    public var optionalHa: Bool
    public var raw: JSONObject?

    public init(
        type: String = "legacy",
        label: String = "",
        configured: Bool = false,
        optionalHa: Bool = false,
        raw: JSONObject? = nil
    ) {
        self.type = type
        self.label = label
        self.configured = configured
        self.optionalHa = optionalHa
        self.raw = raw
    }

    enum CodingKeys: String, CodingKey {
        case type = "type"
        case label = "label"
        case configured = "configured"
        case optionalHa = "optional_ha"
        case raw = "raw"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.type = try c.decodeIfPresent(String.self, forKey: .type) ?? "legacy"
        self.label = try c.decodeIfPresent(String.self, forKey: .label) ?? ""
        self.configured = try c.decodeIfPresent(Bool.self, forKey: .configured) ?? false
        self.optionalHa = try c.decodeIfPresent(Bool.self, forKey: .optionalHa) ?? false
        self.raw = try c.decodeIfPresent(JSONObject.self, forKey: .raw)
    }
}

// Grid14a.kt
public struct Grid14aSignal: Codable, Equatable, Sendable {
    public var key: String?
    public var source: String?
    public var state: String?
    public var limitW: Double?
    public var detail: String?
    public var error: String?
    public var ignored: Bool

    public init(
        key: String? = nil,
        source: String? = nil,
        state: String? = nil,
        limitW: Double? = nil,
        detail: String? = nil,
        error: String? = nil,
        ignored: Bool = false
    ) {
        self.key = key
        self.source = source
        self.state = state
        self.limitW = limitW
        self.detail = detail
        self.error = error
        self.ignored = ignored
    }

    enum CodingKeys: String, CodingKey {
        case key = "key"
        case source = "source"
        case state = "state"
        case limitW = "limit_w"
        case detail = "detail"
        case error = "error"
        case ignored = "ignored"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.key = try c.decodeIfPresent(String.self, forKey: .key)
        self.source = try c.decodeIfPresent(String.self, forKey: .source)
        self.state = try c.decodeIfPresent(String.self, forKey: .state)
        self.limitW = try c.decodeIfPresent(Double.self, forKey: .limitW)
        self.detail = try c.decodeIfPresent(String.self, forKey: .detail)
        self.error = try c.decodeIfPresent(String.self, forKey: .error)
        self.ignored = try c.decodeIfPresent(Bool.self, forKey: .ignored) ?? false
    }
}

// Grid14a.kt
public struct Grid14aTestRun: Codable, Equatable, Sendable {
    public var mode: String
    public var limitW: Double?
    public var entityId: String?
    public var by: String?
    public var until: String?
    public var remainingS: Int?
    public var minutes: Int?

    public init(
        mode: String = "manual",
        limitW: Double? = nil,
        entityId: String? = nil,
        by: String? = nil,
        until: String? = nil,
        remainingS: Int? = nil,
        minutes: Int? = nil
    ) {
        self.mode = mode
        self.limitW = limitW
        self.entityId = entityId
        self.by = by
        self.until = until
        self.remainingS = remainingS
        self.minutes = minutes
    }

    enum CodingKeys: String, CodingKey {
        case mode = "mode"
        case limitW = "limit_w"
        case entityId = "entity_id"
        case by = "by"
        case until = "until"
        case remainingS = "remaining_s"
        case minutes = "minutes"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.mode = try c.decodeIfPresent(String.self, forKey: .mode) ?? "manual"
        self.limitW = try c.decodeIfPresent(Double.self, forKey: .limitW)
        self.entityId = try c.decodeIfPresent(String.self, forKey: .entityId)
        self.by = try c.decodeIfPresent(String.self, forKey: .by)
        self.until = try c.decodeIfPresent(String.self, forKey: .until)
        self.remainingS = try c.decodeIfPresent(Int.self, forKey: .remainingS)
        self.minutes = try c.decodeIfPresent(Int.self, forKey: .minutes)
    }
}

// Grid14a.kt
public struct Grid14aEvent: Codable, Equatable, Sendable {
    public var at: String
    public var kind: String
    public var text: String
    public var by: String?

    public init(
        at: String,
        kind: String = "",
        text: String = "",
        by: String? = nil
    ) {
        self.at = at
        self.kind = kind
        self.text = text
        self.by = by
    }

    enum CodingKeys: String, CodingKey {
        case at = "at"
        case kind = "kind"
        case text = "text"
        case by = "by"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.at = try c.decode(String.self, forKey: .at)
        self.kind = try c.decodeIfPresent(String.self, forKey: .kind) ?? ""
        self.text = try c.decodeIfPresent(String.self, forKey: .text) ?? ""
        self.by = try c.decodeIfPresent(String.self, forKey: .by)
    }
}

// Grid14a.kt
public struct Grid14aType: Codable, Equatable, Sendable {
    public var id: String
    public var label: String
    public var valueCapable: Bool
    public var optional: Bool

    public init(
        id: String,
        label: String,
        valueCapable: Bool = false,
        optional: Bool = false
    ) {
        self.id = id
        self.label = label
        self.valueCapable = valueCapable
        self.optional = optional
    }

    enum CodingKeys: String, CodingKey {
        case id = "id"
        case label = "label"
        case valueCapable = "value_capable"
        case optional = "optional"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try c.decode(String.self, forKey: .id)
        self.label = try c.decode(String.self, forKey: .label)
        self.valueCapable = try c.decodeIfPresent(Bool.self, forKey: .valueCapable) ?? false
        self.optional = try c.decodeIfPresent(Bool.self, forKey: .optional) ?? false
    }
}

// Grid14a.kt
public struct Grid14aStatus: Codable, Equatable, Sendable {
    public var source: Grid14aSource
    public var sourceSignal: Grid14aSignal?
    public var active: Bool
    public var signalState: String
    public var limitW: Double?
    public var test: Grid14aTestRun?
    public var testActive: Bool
    public var minimumW: Double
    public var eebusRunning: Bool
    public var types: [Grid14aType]
    public var maxTestMinutes: Int
    public var canEdit: Bool
    public var config: JSONObject?
    public var events: [Grid14aEvent]?
    public var sources: [Grid14aSignal]?

    public init(
        source: Grid14aSource = Grid14aSource(),
        sourceSignal: Grid14aSignal? = nil,
        active: Bool = false,
        signalState: String = "inactive",
        limitW: Double? = nil,
        test: Grid14aTestRun? = nil,
        testActive: Bool = false,
        minimumW: Double = 4200.0,
        eebusRunning: Bool = false,
        types: [Grid14aType] = [],
        maxTestMinutes: Int = 480,
        canEdit: Bool = false,
        config: JSONObject? = nil,
        events: [Grid14aEvent]? = nil,
        sources: [Grid14aSignal]? = nil
    ) {
        self.source = source
        self.sourceSignal = sourceSignal
        self.active = active
        self.signalState = signalState
        self.limitW = limitW
        self.test = test
        self.testActive = testActive
        self.minimumW = minimumW
        self.eebusRunning = eebusRunning
        self.types = types
        self.maxTestMinutes = maxTestMinutes
        self.canEdit = canEdit
        self.config = config
        self.events = events
        self.sources = sources
    }

    enum CodingKeys: String, CodingKey {
        case source = "source"
        case sourceSignal = "source_signal"
        case active = "active"
        case signalState = "signal_state"
        case limitW = "limit_w"
        case test = "test"
        case testActive = "test_active"
        case minimumW = "minimum_w"
        case eebusRunning = "eebus_running"
        case types = "types"
        case maxTestMinutes = "max_test_minutes"
        case canEdit = "can_edit"
        case config = "config"
        case events = "events"
        case sources = "sources"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.source = try c.decodeIfPresent(Grid14aSource.self, forKey: .source) ?? Grid14aSource()
        self.sourceSignal = try c.decodeIfPresent(Grid14aSignal.self, forKey: .sourceSignal)
        self.active = try c.decodeIfPresent(Bool.self, forKey: .active) ?? false
        self.signalState = try c.decodeIfPresent(String.self, forKey: .signalState) ?? "inactive"
        self.limitW = try c.decodeIfPresent(Double.self, forKey: .limitW)
        self.test = try c.decodeIfPresent(Grid14aTestRun.self, forKey: .test)
        self.testActive = try c.decodeIfPresent(Bool.self, forKey: .testActive) ?? false
        self.minimumW = try c.decodeIfPresent(Double.self, forKey: .minimumW) ?? 4200.0
        self.eebusRunning = try c.decodeIfPresent(Bool.self, forKey: .eebusRunning) ?? false
        self.types = try c.decodeIfPresent([Grid14aType].self, forKey: .types) ?? []
        self.maxTestMinutes = try c.decodeIfPresent(Int.self, forKey: .maxTestMinutes) ?? 480
        self.canEdit = try c.decodeIfPresent(Bool.self, forKey: .canEdit) ?? false
        self.config = try c.decodeIfPresent(JSONObject.self, forKey: .config)
        self.events = try c.decodeIfPresent([Grid14aEvent].self, forKey: .events)
        self.sources = try c.decodeIfPresent([Grid14aSignal].self, forKey: .sources)
    }
}

// Help.kt
public struct HelpPageRef: Codable, Equatable, Sendable {
    public var id: String
    public var title: String
    public var section: String
    public var summary: String

    public init(
        id: String,
        title: String,
        section: String = "",
        summary: String = ""
    ) {
        self.id = id
        self.title = title
        self.section = section
        self.summary = summary
    }

    enum CodingKeys: String, CodingKey {
        case id = "id"
        case title = "title"
        case section = "section"
        case summary = "summary"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try c.decode(String.self, forKey: .id)
        self.title = try c.decode(String.self, forKey: .title)
        self.section = try c.decodeIfPresent(String.self, forKey: .section) ?? ""
        self.summary = try c.decodeIfPresent(String.self, forKey: .summary) ?? ""
    }
}

// Help.kt
public struct HelpSection: Codable, Equatable, Sendable {
    public var title: String
    public var pages: [HelpPageRef]

    public init(title: String, pages: [HelpPageRef] = []) {
        self.title = title
        self.pages = pages
    }

    enum CodingKeys: String, CodingKey {
        case title = "title"
        case pages = "pages"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.title = try c.decode(String.self, forKey: .title)
        self.pages = try c.decodeIfPresent([HelpPageRef].self, forKey: .pages) ?? []
    }
}

// Help.kt
public struct HelpIndex: Codable, Equatable, Sendable {
    public var sections: [HelpSection]
    public var contexts: [String: String]

    public init(sections: [HelpSection] = [], contexts: [String: String] = [:]) {
        self.sections = sections
        self.contexts = contexts
    }

    enum CodingKeys: String, CodingKey {
        case sections = "sections"
        case contexts = "contexts"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.sections = try c.decodeIfPresent([HelpSection].self, forKey: .sections) ?? []
        self.contexts = try c.decodeIfPresent([String: String].self, forKey: .contexts) ?? [:]
    }
}

// Help.kt
public struct HelpRelated: Codable, Equatable, Sendable {
    public var id: String
    public var title: String

    public init(id: String, title: String) {
        self.id = id
        self.title = title
    }

    enum CodingKeys: String, CodingKey {
        case id = "id"
        case title = "title"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try c.decode(String.self, forKey: .id)
        self.title = try c.decode(String.self, forKey: .title)
    }
}

// Help.kt
public struct HelpPage: Codable, Equatable, Sendable {
    public var id: String
    public var title: String
    public var section: String
    public var markdown: String
    public var related: [HelpRelated]
    public var hiddenLinks: [String]

    public init(
        id: String,
        title: String,
        section: String = "",
        markdown: String = "",
        related: [HelpRelated] = [],
        hiddenLinks: [String] = []
    ) {
        self.id = id
        self.title = title
        self.section = section
        self.markdown = markdown
        self.related = related
        self.hiddenLinks = hiddenLinks
    }

    enum CodingKeys: String, CodingKey {
        case id = "id"
        case title = "title"
        case section = "section"
        case markdown = "markdown"
        case related = "related"
        case hiddenLinks = "hidden_links"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try c.decode(String.self, forKey: .id)
        self.title = try c.decode(String.self, forKey: .title)
        self.section = try c.decodeIfPresent(String.self, forKey: .section) ?? ""
        self.markdown = try c.decodeIfPresent(String.self, forKey: .markdown) ?? ""
        self.related = try c.decodeIfPresent([HelpRelated].self, forKey: .related) ?? []
        self.hiddenLinks = try c.decodeIfPresent([String].self, forKey: .hiddenLinks) ?? []
    }
}

// Help.kt
public struct HelpHit: Codable, Equatable, Sendable {
    public var id: String
    public var title: String
    public var section: String
    public var snippet: String

    public init(
        id: String,
        title: String,
        section: String = "",
        snippet: String = ""
    ) {
        self.id = id
        self.title = title
        self.section = section
        self.snippet = snippet
    }

    enum CodingKeys: String, CodingKey {
        case id = "id"
        case title = "title"
        case section = "section"
        case snippet = "snippet"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try c.decode(String.self, forKey: .id)
        self.title = try c.decode(String.self, forKey: .title)
        self.section = try c.decodeIfPresent(String.self, forKey: .section) ?? ""
        self.snippet = try c.decodeIfPresent(String.self, forKey: .snippet) ?? ""
    }
}

// Help.kt
public struct HelpSearch: Codable, Equatable, Sendable {
    public var query: String
    public var results: [HelpHit]

    public init(query: String = "", results: [HelpHit] = []) {
        self.query = query
        self.results = results
    }

    enum CodingKeys: String, CodingKey {
        case query = "query"
        case results = "results"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.query = try c.decodeIfPresent(String.self, forKey: .query) ?? ""
        self.results = try c.decodeIfPresent([HelpHit].self, forKey: .results) ?? []
    }
}

// PriceControl.kt
public struct PriceControl: Codable, Equatable, Sendable {
    public var enabled: Bool
    public var methods: [PriceMethod]
    public var rules: [JSONObject]
    public var devices: [PriceDevice]
    public var priceSource: String?
    public var priceSourceLabel: String?
    public var dynamic: Bool
    public var priceNote: String?
    public var priceNowCtKwh: Double?

    public init(
        enabled: Bool = true,
        methods: [PriceMethod] = [],
        rules: [JSONObject] = [],
        devices: [PriceDevice] = [],
        priceSource: String? = nil,
        priceSourceLabel: String? = nil,
        dynamic: Bool = false,
        priceNote: String? = nil,
        priceNowCtKwh: Double? = nil
    ) {
        self.enabled = enabled
        self.methods = methods
        self.rules = rules
        self.devices = devices
        self.priceSource = priceSource
        self.priceSourceLabel = priceSourceLabel
        self.dynamic = dynamic
        self.priceNote = priceNote
        self.priceNowCtKwh = priceNowCtKwh
    }

    enum CodingKeys: String, CodingKey {
        case enabled = "enabled"
        case methods = "methods"
        case rules = "rules"
        case devices = "devices"
        case priceSource = "price_source"
        case priceSourceLabel = "price_source_label"
        case dynamic = "dynamic"
        case priceNote = "price_note"
        case priceNowCtKwh = "price_now_ct_kwh"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.enabled = try c.decodeIfPresent(Bool.self, forKey: .enabled) ?? true
        self.methods = try c.decodeIfPresent([PriceMethod].self, forKey: .methods) ?? []
        self.rules = try c.decodeIfPresent([JSONObject].self, forKey: .rules) ?? []
        self.devices = try c.decodeIfPresent([PriceDevice].self, forKey: .devices) ?? []
        self.priceSource = try c.decodeIfPresent(String.self, forKey: .priceSource)
        self.priceSourceLabel = try c.decodeIfPresent(String.self, forKey: .priceSourceLabel)
        self.dynamic = try c.decodeIfPresent(Bool.self, forKey: .dynamic) ?? false
        self.priceNote = try c.decodeIfPresent(String.self, forKey: .priceNote)
        self.priceNowCtKwh = try c.decodeIfPresent(Double.self, forKey: .priceNowCtKwh)
    }
}

// PriceControl.kt
public struct PriceMethod: Codable, Equatable, Sendable {
    public var id: String
    public var label: String
    public var kind: String?
    public var fields: [PriceField]

    public init(
        id: String,
        label: String,
        kind: String? = nil,
        fields: [PriceField] = []
    ) {
        self.id = id
        self.label = label
        self.kind = kind
        self.fields = fields
    }

    enum CodingKeys: String, CodingKey {
        case id = "id"
        case label = "label"
        case kind = "kind"
        case fields = "fields"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try c.decode(String.self, forKey: .id)
        self.label = try c.decode(String.self, forKey: .label)
        self.kind = try c.decodeIfPresent(String.self, forKey: .kind)
        self.fields = try c.decodeIfPresent([PriceField].self, forKey: .fields) ?? []
    }
}

// PriceControl.kt
public struct PriceField: Codable, Equatable, Sendable {
    public var key: String
    public var label: String
    public var type: String
    public var unit: String?
    public var min: Double?
    public var max: Double?
    public var placeholder: String?
    public var help: String?
    public var required: Bool
    public var `default`: JSONValue?
    public var options: [PriceOption]
    public var methods: [String]?
    public var modes: [String]?
    public var hiddenIf: String?

    public init(
        key: String,
        label: String,
        type: String,
        unit: String? = nil,
        min: Double? = nil,
        max: Double? = nil,
        placeholder: String? = nil,
        help: String? = nil,
        required: Bool = false,
        default: JSONValue? = nil,
        options: [PriceOption] = [],
        methods: [String]? = nil,
        modes: [String]? = nil,
        hiddenIf: String? = nil
    ) {
        self.key = key
        self.label = label
        self.type = type
        self.unit = unit
        self.min = min
        self.max = max
        self.placeholder = placeholder
        self.help = help
        self.required = required
        self.default = `default`
        self.options = options
        self.methods = methods
        self.modes = modes
        self.hiddenIf = hiddenIf
    }

    enum CodingKeys: String, CodingKey {
        case key = "key"
        case label = "label"
        case type = "type"
        case unit = "unit"
        case min = "min"
        case max = "max"
        case placeholder = "placeholder"
        case help = "help"
        case required = "required"
        case `default` = "default"
        case options = "options"
        case methods = "methods"
        case modes = "modes"
        case hiddenIf = "hidden_if"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.key = try c.decode(String.self, forKey: .key)
        self.label = try c.decode(String.self, forKey: .label)
        self.type = try c.decode(String.self, forKey: .type)
        self.unit = try c.decodeIfPresent(String.self, forKey: .unit)
        self.min = try c.decodeIfPresent(Double.self, forKey: .min)
        self.max = try c.decodeIfPresent(Double.self, forKey: .max)
        self.placeholder = try c.decodeIfPresent(String.self, forKey: .placeholder)
        self.help = try c.decodeIfPresent(String.self, forKey: .help)
        self.required = try c.decodeIfPresent(Bool.self, forKey: .required) ?? false
        self.default = try c.decodeIfPresent(JSONValue.self, forKey: .`default`)
        self.options = try c.decodeIfPresent([PriceOption].self, forKey: .options) ?? []
        self.methods = try c.decodeIfPresent([String].self, forKey: .methods)
        self.modes = try c.decodeIfPresent([String].self, forKey: .modes)
        self.hiddenIf = try c.decodeIfPresent(String.self, forKey: .hiddenIf)
    }
}

// PriceControl.kt
public struct PriceOption: Codable, Equatable, Sendable {
    public var value: String
    public var label: String

    public init(value: String, label: String) {
        self.value = value
        self.label = label
    }

    enum CodingKeys: String, CodingKey {
        case value = "value"
        case label = "label"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.value = try c.decode(String.self, forKey: .value)
        self.label = try c.decode(String.self, forKey: .label)
    }
}

// PriceControl.kt
public struct PriceDevice: Codable, Equatable, Sendable {
    public var deviceId: String
    public var name: String
    public var category: String?
    public var vendor: String?
    public var methods: [String]
    public var contacts: [String]
    public var batteryModes: [String]?
    public var sgContacts: Bool

    public init(
        deviceId: String,
        name: String,
        category: String? = nil,
        vendor: String? = nil,
        methods: [String] = [],
        contacts: [String] = [],
        batteryModes: [String]? = nil,
        sgContacts: Bool = false
    ) {
        self.deviceId = deviceId
        self.name = name
        self.category = category
        self.vendor = vendor
        self.methods = methods
        self.contacts = contacts
        self.batteryModes = batteryModes
        self.sgContacts = sgContacts
    }

    enum CodingKeys: String, CodingKey {
        case deviceId = "device_id"
        case name = "name"
        case category = "category"
        case vendor = "vendor"
        case methods = "methods"
        case contacts = "contacts"
        case batteryModes = "battery_modes"
        case sgContacts = "sg_contacts"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.deviceId = try c.decode(String.self, forKey: .deviceId)
        self.name = try c.decode(String.self, forKey: .name)
        self.category = try c.decodeIfPresent(String.self, forKey: .category)
        self.vendor = try c.decodeIfPresent(String.self, forKey: .vendor)
        self.methods = try c.decodeIfPresent([String].self, forKey: .methods) ?? []
        self.contacts = try c.decodeIfPresent([String].self, forKey: .contacts) ?? []
        self.batteryModes = try c.decodeIfPresent([String].self, forKey: .batteryModes)
        self.sgContacts = try c.decodeIfPresent(Bool.self, forKey: .sgContacts) ?? false
    }
}

// PriceControl.kt
public struct DeviceContactsInfo: Codable, Equatable, Sendable {
    public var supported: Bool
    public var fields: [PriceField]
    public var relays: [PriceOption]
    public var contacts: JSONObject

    public init(
        supported: Bool = false,
        fields: [PriceField] = [],
        relays: [PriceOption] = [],
        contacts: JSONObject = [:]
    ) {
        self.supported = supported
        self.fields = fields
        self.relays = relays
        self.contacts = contacts
    }

    enum CodingKeys: String, CodingKey {
        case supported = "supported"
        case fields = "fields"
        case relays = "relays"
        case contacts = "contacts"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.supported = try c.decodeIfPresent(Bool.self, forKey: .supported) ?? false
        self.fields = try c.decodeIfPresent([PriceField].self, forKey: .fields) ?? []
        self.relays = try c.decodeIfPresent([PriceOption].self, forKey: .relays) ?? []
        self.contacts = try c.decodeIfPresent(JSONObject.self, forKey: .contacts) ?? [:]
    }
}

// EnergySankey.kt
public struct EnergyFlowKwh: Codable, Equatable, Sendable {
    public var source: String
    public var target: String
    public var kwh: Double

    public init(
        source: String,
        target: String,
        kwh: Double = 0.0
    ) {
        self.source = source
        self.target = target
        self.kwh = kwh
    }

    enum CodingKeys: String, CodingKey {
        case source = "source"
        case target = "target"
        case kwh = "kwh"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.source = try c.decode(String.self, forKey: .source)
        self.target = try c.decode(String.self, forKey: .target)
        self.kwh = try c.decodeIfPresent(Double.self, forKey: .kwh) ?? 0.0
    }
}

// EnergySankey.kt
public struct EnergyDeviceKwh: Codable, Equatable, Sendable {
    public var id: String
    public var name: String
    public var kwh: Double

    public init(
        id: String,
        name: String = "",
        kwh: Double = 0.0
    ) {
        self.id = id
        self.name = name
        self.kwh = kwh
    }

    enum CodingKeys: String, CodingKey {
        case id = "id"
        case name = "name"
        case kwh = "kwh"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = try c.decode(String.self, forKey: .id)
        self.name = try c.decodeIfPresent(String.self, forKey: .name) ?? ""
        self.kwh = try c.decodeIfPresent(Double.self, forKey: .kwh) ?? 0.0
    }
}

// Demo.kt
public struct DemoInfo: Codable, Equatable, Sendable {
    public var demo: Bool
    public var message: String?
    public var resetHours: Int?
    public var nextReset: String?

    public init(
        demo: Bool = false,
        message: String? = nil,
        resetHours: Int? = nil,
        nextReset: String? = nil
    ) {
        self.demo = demo
        self.message = message
        self.resetHours = resetHours
        self.nextReset = nextReset
    }

    enum CodingKeys: String, CodingKey {
        case demo = "demo"
        case message = "message"
        case resetHours = "reset_hours"
        case nextReset = "next_reset"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.demo = try c.decodeIfPresent(Bool.self, forKey: .demo) ?? false
        self.message = try c.decodeIfPresent(String.self, forKey: .message)
        self.resetHours = try c.decodeIfPresent(Int.self, forKey: .resetHours)
        self.nextReset = try c.decodeIfPresent(String.self, forKey: .nextReset)
    }
}

// models_extra.kt
public struct ChargeSessionInfo: Codable, Equatable, Sendable {
    public var socPercent: Double?
    public var socSource: String?
    public var enteredSoc: Double?
    public var enteredAt: String?
    public var limitKwh: Double?
    public var limitSoc: Double?
    public var energyKwh: Double?
    public var needsSoc: Bool
    public var batteryKnown: Bool

    public init(
        socPercent: Double? = nil,
        socSource: String? = nil,
        enteredSoc: Double? = nil,
        enteredAt: String? = nil,
        limitKwh: Double? = nil,
        limitSoc: Double? = nil,
        energyKwh: Double? = nil,
        needsSoc: Bool = false,
        batteryKnown: Bool = false
    ) {
        self.socPercent = socPercent
        self.socSource = socSource
        self.enteredSoc = enteredSoc
        self.enteredAt = enteredAt
        self.limitKwh = limitKwh
        self.limitSoc = limitSoc
        self.energyKwh = energyKwh
        self.needsSoc = needsSoc
        self.batteryKnown = batteryKnown
    }

    enum CodingKeys: String, CodingKey {
        case socPercent = "soc_percent"
        case socSource = "soc_source"
        case enteredSoc = "entered_soc"
        case enteredAt = "entered_at"
        case limitKwh = "limit_kwh"
        case limitSoc = "limit_soc"
        case energyKwh = "energy_kwh"
        case needsSoc = "needs_soc"
        case batteryKnown = "battery_known"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.socPercent = try c.decodeIfPresent(Double.self, forKey: .socPercent)
        self.socSource = try c.decodeIfPresent(String.self, forKey: .socSource)
        self.enteredSoc = try c.decodeIfPresent(Double.self, forKey: .enteredSoc)
        self.enteredAt = try c.decodeIfPresent(String.self, forKey: .enteredAt)
        self.limitKwh = try c.decodeIfPresent(Double.self, forKey: .limitKwh)
        self.limitSoc = try c.decodeIfPresent(Double.self, forKey: .limitSoc)
        self.energyKwh = try c.decodeIfPresent(Double.self, forKey: .energyKwh)
        self.needsSoc = try c.decodeIfPresent(Bool.self, forKey: .needsSoc) ?? false
        self.batteryKnown = try c.decodeIfPresent(Bool.self, forKey: .batteryKnown) ?? false
    }
}

// models_extra.kt
public struct SessionLimit: Codable, Equatable, Sendable {
    public var kind: String
    public var reason: String

    public init(kind: String = "", reason: String = "") {
        self.kind = kind
        self.reason = reason
    }

    enum CodingKeys: String, CodingKey {
        case kind = "kind"
        case reason = "reason"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.kind = try c.decodeIfPresent(String.self, forKey: .kind) ?? ""
        self.reason = try c.decodeIfPresent(String.self, forKey: .reason) ?? ""
    }
}

// models_extra.kt
public struct MinCharge: Codable, Equatable, Sendable {
    public var soc: Double?
    public var minSoc: Double?
    public var kwh: Double?
    public var boost: Bool
    public var reason: String

    public init(
        soc: Double? = nil,
        minSoc: Double? = nil,
        kwh: Double? = nil,
        boost: Bool = false,
        reason: String = ""
    ) {
        self.soc = soc
        self.minSoc = minSoc
        self.kwh = kwh
        self.boost = boost
        self.reason = reason
    }

    enum CodingKeys: String, CodingKey {
        case soc = "soc"
        case minSoc = "min_soc"
        case kwh = "kwh"
        case boost = "boost"
        case reason = "reason"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.soc = try c.decodeIfPresent(Double.self, forKey: .soc)
        self.minSoc = try c.decodeIfPresent(Double.self, forKey: .minSoc)
        self.kwh = try c.decodeIfPresent(Double.self, forKey: .kwh)
        self.boost = try c.decodeIfPresent(Bool.self, forKey: .boost) ?? false
        self.reason = try c.decodeIfPresent(String.self, forKey: .reason) ?? ""
    }
}

// models_extra.kt
public struct VehicleLive: Codable, Equatable, Sendable {
    public var provider: String
    public var providerLabel: String
    public var chargingStateLabel: String?
    public var odometerKm: Double?
    public var capturedAt: String?
    public var error: String?
    public var errorType: String?
    public var keyWarning: String?
    public var needsLogin: Bool
    public var loginUserCode: String?
    public var loginUrl: String?
    public var loginPaste: Bool

    public init(
        provider: String = "",
        providerLabel: String = "",
        chargingStateLabel: String? = nil,
        odometerKm: Double? = nil,
        capturedAt: String? = nil,
        error: String? = nil,
        errorType: String? = nil,
        keyWarning: String? = nil,
        needsLogin: Bool = false,
        loginUserCode: String? = nil,
        loginUrl: String? = nil,
        loginPaste: Bool = false
    ) {
        self.provider = provider
        self.providerLabel = providerLabel
        self.chargingStateLabel = chargingStateLabel
        self.odometerKm = odometerKm
        self.capturedAt = capturedAt
        self.error = error
        self.errorType = errorType
        self.keyWarning = keyWarning
        self.needsLogin = needsLogin
        self.loginUserCode = loginUserCode
        self.loginUrl = loginUrl
        self.loginPaste = loginPaste
    }

    enum CodingKeys: String, CodingKey {
        case provider = "provider"
        case providerLabel = "provider_label"
        case chargingStateLabel = "charging_state_label"
        case odometerKm = "odometer_km"
        case capturedAt = "captured_at"
        case error = "error"
        case errorType = "error_type"
        case keyWarning = "key_warning"
        case needsLogin = "needs_login"
        case loginUserCode = "login_user_code"
        case loginUrl = "login_url"
        case loginPaste = "login_paste"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.provider = try c.decodeIfPresent(String.self, forKey: .provider) ?? ""
        self.providerLabel = try c.decodeIfPresent(String.self, forKey: .providerLabel) ?? ""
        self.chargingStateLabel = try c.decodeIfPresent(String.self, forKey: .chargingStateLabel)
        self.odometerKm = try c.decodeIfPresent(Double.self, forKey: .odometerKm)
        self.capturedAt = try c.decodeIfPresent(String.self, forKey: .capturedAt)
        self.error = try c.decodeIfPresent(String.self, forKey: .error)
        self.errorType = try c.decodeIfPresent(String.self, forKey: .errorType)
        self.keyWarning = try c.decodeIfPresent(String.self, forKey: .keyWarning)
        self.needsLogin = try c.decodeIfPresent(Bool.self, forKey: .needsLogin) ?? false
        self.loginUserCode = try c.decodeIfPresent(String.self, forKey: .loginUserCode)
        self.loginUrl = try c.decodeIfPresent(String.self, forKey: .loginUrl)
        self.loginPaste = try c.decodeIfPresent(Bool.self, forKey: .loginPaste) ?? false
    }
}

// models_extra.kt
public struct VehicleLogin: Codable, Equatable, Sendable {
    public var userCode: String?
    public var verificationUri: String?
    public var paste: Bool

    public init(
        userCode: String? = nil,
        verificationUri: String? = nil,
        paste: Bool = false
    ) {
        self.userCode = userCode
        self.verificationUri = verificationUri
        self.paste = paste
    }

    enum CodingKeys: String, CodingKey {
        case userCode = "user_code"
        case verificationUri = "verification_uri"
        case paste = "paste"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.userCode = try c.decodeIfPresent(String.self, forKey: .userCode)
        self.verificationUri = try c.decodeIfPresent(String.self, forKey: .verificationUri)
        self.paste = try c.decodeIfPresent(Bool.self, forKey: .paste) ?? false
    }
}

// models_extra.kt
public struct ReportsOverview: Codable, Equatable, Sendable {
    public var settings: ReportSettings
    public var latest: [String: String]
    public var firstDay: String?
    public var unread: [ReportRef]

    public init(
        settings: ReportSettings = ReportSettings(),
        latest: [String: String] = [:],
        firstDay: String? = nil,
        unread: [ReportRef] = []
    ) {
        self.settings = settings
        self.latest = latest
        self.firstDay = firstDay
        self.unread = unread
    }

    enum CodingKeys: String, CodingKey {
        case settings = "settings"
        case latest = "latest"
        case firstDay = "first_day"
        case unread = "unread"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.settings = try c.decodeIfPresent(ReportSettings.self, forKey: .settings) ?? ReportSettings()
        self.latest = try c.decodeIfPresent([String: String].self, forKey: .latest) ?? [:]
        self.firstDay = try c.decodeIfPresent(String.self, forKey: .firstDay)
        self.unread = try c.decodeIfPresent([ReportRef].self, forKey: .unread) ?? []
    }
}

// models_extra.kt
public struct ReportSettings: Codable, Equatable, Sendable {
    public var periods: [String]
    public var method: String
    public var provider: String?

    public init(
        periods: [String] = [],
        method: String = "algorithm",
        provider: String? = nil
    ) {
        self.periods = periods
        self.method = method
        self.provider = provider
    }

    enum CodingKeys: String, CodingKey {
        case periods = "periods"
        case method = "method"
        case provider = "provider"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.periods = try c.decodeIfPresent([String].self, forKey: .periods) ?? []
        self.method = try c.decodeIfPresent(String.self, forKey: .method) ?? "algorithm"
        self.provider = try c.decodeIfPresent(String.self, forKey: .provider)
    }
}

// models_extra.kt
public struct ReportRef: Codable, Equatable, Sendable {
    public var period: String
    public var start: String

    public init(period: String, start: String) {
        self.period = period
        self.start = start
    }

    enum CodingKeys: String, CodingKey {
        case period = "period"
        case start = "start"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.period = try c.decode(String.self, forKey: .period)
        self.start = try c.decode(String.self, forKey: .start)
    }
}

// models_extra.kt
public struct EnergyReport: Codable, Equatable, Sendable {
    public var period: String
    public var start: String
    public var end: String
    public var hasData: Bool
    public var unit: String
    public var unitsMeasured: Int
    public var unitsExpected: Int
    public var values: [ReportValue]
    public var comparisons: [ReportComparison]
    public var summary: [String]
    public var unread: Bool

    public init(
        period: String,
        start: String,
        end: String,
        hasData: Bool = false,
        unit: String = "day",
        unitsMeasured: Int = 0,
        unitsExpected: Int = 0,
        values: [ReportValue] = [],
        comparisons: [ReportComparison] = [],
        summary: [String] = [],
        unread: Bool = false
    ) {
        self.period = period
        self.start = start
        self.end = end
        self.hasData = hasData
        self.unit = unit
        self.unitsMeasured = unitsMeasured
        self.unitsExpected = unitsExpected
        self.values = values
        self.comparisons = comparisons
        self.summary = summary
        self.unread = unread
    }

    enum CodingKeys: String, CodingKey {
        case period = "period"
        case start = "start"
        case end = "end"
        case hasData = "has_data"
        case unit = "unit"
        case unitsMeasured = "units_measured"
        case unitsExpected = "units_expected"
        case values = "values"
        case comparisons = "comparisons"
        case summary = "summary"
        case unread = "unread"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.period = try c.decode(String.self, forKey: .period)
        self.start = try c.decode(String.self, forKey: .start)
        self.end = try c.decode(String.self, forKey: .end)
        self.hasData = try c.decodeIfPresent(Bool.self, forKey: .hasData) ?? false
        self.unit = try c.decodeIfPresent(String.self, forKey: .unit) ?? "day"
        self.unitsMeasured = try c.decodeIfPresent(Int.self, forKey: .unitsMeasured) ?? 0
        self.unitsExpected = try c.decodeIfPresent(Int.self, forKey: .unitsExpected) ?? 0
        self.values = try c.decodeIfPresent([ReportValue].self, forKey: .values) ?? []
        self.comparisons = try c.decodeIfPresent([ReportComparison].self, forKey: .comparisons) ?? []
        self.summary = try c.decodeIfPresent([String].self, forKey: .summary) ?? []
        self.unread = try c.decodeIfPresent(Bool.self, forKey: .unread) ?? false
    }
}

// models_extra.kt
public struct ReportValue: Codable, Equatable, Sendable {
    public var key: String
    public var label: String
    public var unit: String
    public var better: String?
    public var value: Double?
    public var units: Int
    public var complete: Bool

    public init(
        key: String,
        label: String,
        unit: String = "kwh",
        better: String? = nil,
        value: Double? = nil,
        units: Int = 0,
        complete: Bool = true
    ) {
        self.key = key
        self.label = label
        self.unit = unit
        self.better = better
        self.value = value
        self.units = units
        self.complete = complete
    }

    enum CodingKeys: String, CodingKey {
        case key = "key"
        case label = "label"
        case unit = "unit"
        case better = "better"
        case value = "value"
        case units = "units"
        case complete = "complete"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.key = try c.decode(String.self, forKey: .key)
        self.label = try c.decode(String.self, forKey: .label)
        self.unit = try c.decodeIfPresent(String.self, forKey: .unit) ?? "kwh"
        self.better = try c.decodeIfPresent(String.self, forKey: .better)
        self.value = try c.decodeIfPresent(Double.self, forKey: .value)
        self.units = try c.decodeIfPresent(Int.self, forKey: .units) ?? 0
        self.complete = try c.decodeIfPresent(Bool.self, forKey: .complete) ?? true
    }
}

// models_extra.kt
public struct ReportComparison: Codable, Equatable, Sendable {
    public var key: String
    public var label: String
    public var start: String
    public var unitsExpected: Int
    public var available: Bool
    public var metrics: [ReportMetric]
    public var findings: [String]

    public init(
        key: String,
        label: String,
        start: String,
        unitsExpected: Int = 0,
        available: Bool = false,
        metrics: [ReportMetric] = [],
        findings: [String] = []
    ) {
        self.key = key
        self.label = label
        self.start = start
        self.unitsExpected = unitsExpected
        self.available = available
        self.metrics = metrics
        self.findings = findings
    }

    enum CodingKeys: String, CodingKey {
        case key = "key"
        case label = "label"
        case start = "start"
        case unitsExpected = "units_expected"
        case available = "available"
        case metrics = "metrics"
        case findings = "findings"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.key = try c.decode(String.self, forKey: .key)
        self.label = try c.decode(String.self, forKey: .label)
        self.start = try c.decode(String.self, forKey: .start)
        self.unitsExpected = try c.decodeIfPresent(Int.self, forKey: .unitsExpected) ?? 0
        self.available = try c.decodeIfPresent(Bool.self, forKey: .available) ?? false
        self.metrics = try c.decodeIfPresent([ReportMetric].self, forKey: .metrics) ?? []
        self.findings = try c.decodeIfPresent([String].self, forKey: .findings) ?? []
    }
}

// models_extra.kt
public struct ReportMetric: Codable, Equatable, Sendable {
    public var key: String
    public var value: Double
    public var reference: Double
    public var diff: Double
    public var diffPct: Double?
    public var basis: String
    public var units: Int

    public init(
        key: String,
        value: Double,
        reference: Double,
        diff: Double,
        diffPct: Double? = nil,
        basis: String = "full",
        units: Int = 0
    ) {
        self.key = key
        self.value = value
        self.reference = reference
        self.diff = diff
        self.diffPct = diffPct
        self.basis = basis
        self.units = units
    }

    enum CodingKeys: String, CodingKey {
        case key = "key"
        case value = "value"
        case reference = "reference"
        case diff = "diff"
        case diffPct = "diff_pct"
        case basis = "basis"
        case units = "units"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.key = try c.decode(String.self, forKey: .key)
        self.value = try c.decode(Double.self, forKey: .value)
        self.reference = try c.decode(Double.self, forKey: .reference)
        self.diff = try c.decode(Double.self, forKey: .diff)
        self.diffPct = try c.decodeIfPresent(Double.self, forKey: .diffPct)
        self.basis = try c.decodeIfPresent(String.self, forKey: .basis) ?? "full"
        self.units = try c.decodeIfPresent(Int.self, forKey: .units) ?? 0
    }
}

// models_extra.kt
public struct SupplierOverview: Codable, Equatable, Sendable {
    public var yearEndReadings: YearEndReadings?
    public var annualBillEnabled: Bool

    public init(yearEndReadings: YearEndReadings? = nil, annualBillEnabled: Bool = false) {
        self.yearEndReadings = yearEndReadings
        self.annualBillEnabled = annualBillEnabled
    }

    enum CodingKeys: String, CodingKey {
        case yearEndReadings = "year_end_readings"
        case annualBillEnabled = "annual_bill_enabled"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.yearEndReadings = try c.decodeIfPresent(YearEndReadings.self, forKey: .yearEndReadings)
        self.annualBillEnabled = try c.decodeIfPresent(Bool.self, forKey: .annualBillEnabled) ?? false
    }
}

// models_extra.kt
public struct YearEndReadings: Codable, Equatable, Sendable {
    public var date: String
    public var readings: [YearEndReading]

    public init(date: String, readings: [YearEndReading] = []) {
        self.date = date
        self.readings = readings
    }

    enum CodingKeys: String, CodingKey {
        case date = "date"
        case readings = "readings"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.date = try c.decode(String.self, forKey: .date)
        self.readings = try c.decodeIfPresent([YearEndReading].self, forKey: .readings) ?? []
    }
}

// models_extra.kt
public struct YearEndReading: Codable, Equatable, Sendable {
    public var label: String
    public var source: String?
    public var readAt: String?
    public var valueKwh: Double?
    public var calculated: Bool
    public var approx: Bool

    public init(
        label: String,
        source: String? = nil,
        readAt: String? = nil,
        valueKwh: Double? = nil,
        calculated: Bool = true,
        approx: Bool = false
    ) {
        self.label = label
        self.source = source
        self.readAt = readAt
        self.valueKwh = valueKwh
        self.calculated = calculated
        self.approx = approx
    }

    enum CodingKeys: String, CodingKey {
        case label = "label"
        case source = "source"
        case readAt = "read_at"
        case valueKwh = "value_kwh"
        case calculated = "calculated"
        case approx = "approx"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.label = try c.decode(String.self, forKey: .label)
        self.source = try c.decodeIfPresent(String.self, forKey: .source)
        self.readAt = try c.decodeIfPresent(String.self, forKey: .readAt)
        self.valueKwh = try c.decodeIfPresent(Double.self, forKey: .valueKwh)
        self.calculated = try c.decodeIfPresent(Bool.self, forKey: .calculated) ?? true
        self.approx = try c.decodeIfPresent(Bool.self, forKey: .approx) ?? false
    }
}

// models_extra.kt
public struct AnnualBill: Codable, Equatable, Sendable {
    public var consumption: AnnualConsumption

    public init(consumption: AnnualConsumption = AnnualConsumption()) {
        self.consumption = consumption
    }

    enum CodingKeys: String, CodingKey {
        case consumption = "consumption"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.consumption = try c.decodeIfPresent(AnnualConsumption.self, forKey: .consumption) ?? AnnualConsumption()
    }
}

// models_extra.kt
public struct AnnualConsumption: Codable, Equatable, Sendable {
    public var startReadingAuto: Bool

    public init(startReadingAuto: Bool = false) {
        self.startReadingAuto = startReadingAuto
    }

    enum CodingKeys: String, CodingKey {
        case startReadingAuto = "start_reading_auto"
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.startReadingAuto = try c.decodeIfPresent(Bool.self, forKey: .startReadingAuto) ?? false
    }
}
