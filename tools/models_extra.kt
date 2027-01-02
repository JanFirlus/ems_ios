// Ergänzungen zu den Modellen der Android-App, gelesen von gen_models.py (kein Teil eines Kotlin-Projekts).
// Felder laut ems-stack v0.28.0 (app/schemas.py, app/core/charging.py, app/api/reports.py).

// --- Ladevorgang (ems-stack PR #223) ---

@Serializable
data class ChargePointStatus(
    /** Laufender Ladevorgang, null = nichts angesteckt bzw. älteres EMS. */
    val session: ChargeSessionInfo? = null,
    /** Grenze dieses Ladevorgangs erreicht. */
    val sessionLimit: SessionLimit? = null,
    /** Mindestladestand wird gerade geladen. */
    val minCharge: MinCharge? = null,
)

@Serializable
data class ChargeSessionInfo(
    val socPercent: Double? = null,
    val socSource: String? = null,
    val enteredSoc: Double? = null,
    val enteredAt: String? = null,
    val limitKwh: Double? = null,
    val limitSoc: Double? = null,
    val energyKwh: Double? = null,
    val needsSoc: Boolean = false,
    val batteryKnown: Boolean = false,
)

@Serializable
data class SessionLimit(
    /** kwh | soc */
    val kind: String = "",
    val reason: String = "",
)

@Serializable
data class MinCharge(
    val soc: Double? = null,
    val minSoc: Double? = null,
    val kwh: Double? = null,
    val boost: Boolean = false,
    val reason: String = "",
)

// --- Fahrzeuge (ems-stack PR #223, #229) ---

@Serializable
data class Vehicle(
    val octopusDeviceId: String? = null,
    val batteryKwh: Double? = null,
    val apiProvider: String? = null,
    val live: VehicleLive? = null,
    /** api | ha | octopus | manual */
    val socSource: String? = null,
    val socEstimated: Boolean = false,
    val socReported: Double? = null,
    val socAt: String? = null,
    /** captured | reported | changed | fetched | entered */
    val socAtKind: String? = null,
    val socStaleAfterS: Int = 6 * 3600,
    val socLastPercent: Double? = null,
    val socLastAt: String? = null,
    val rangeKm: Double? = null,
    val minSoc: Double? = null,
    val minSocBoost: Boolean = true,
    /** Mindestladung ohne Ladestand, null = EMS kennt sie noch nicht. */
    val minKwh: Double? = null,
)

@Serializable
data class VehicleLive(
    val provider: String = "",
    val providerLabel: String = "",
    val chargingStateLabel: String? = null,
    val odometerKm: Double? = null,
    val capturedAt: String? = null,
    val error: String? = null,
    val errorType: String? = null,
    val keyWarning: String? = null,
    val needsLogin: Boolean = false,
    val loginUserCode: String? = null,
    val loginUrl: String? = null,
    /** Zieladresse der Anmeldung im EMS einfügen (Volvo ohne öffentliche Adresse, PSA). */
    val loginPaste: Boolean = false,
)

@Serializable
data class VehicleLogin(
    val userCode: String? = null,
    val verificationUri: String? = null,
    val paste: Boolean = false,
)

// --- Energieberichte (ems-stack PR #225) ---
// Der KI-Teil der Antworten fehlt hier mit Absicht: Die App zeigt ihn nicht.

@Serializable
data class ReportsOverview(
    val settings: ReportSettings = ReportSettings(),
    /** Zeitraum -> erster Tag des letzten abgeschlossenen */
    val latest: Map<String, String> = emptyMap(),
    val firstDay: String? = null,
    val unread: List<ReportRef> = emptyList(),
)

@Serializable
data class ReportSettings(
    /** day | week | month | year */
    val periods: List<String> = emptyList(),
    /** algorithm | ai */
    val method: String = "algorithm",
    val provider: String? = null,
)

@Serializable
data class ReportRef(val period: String, val start: String)

@Serializable
data class EnergyReport(
    val period: String,
    val start: String,
    val end: String,
    val hasData: Boolean = false,
    /** quarter | day */
    val unit: String = "day",
    val unitsMeasured: Int = 0,
    val unitsExpected: Int = 0,
    val values: List<ReportValue> = emptyList(),
    val comparisons: List<ReportComparison> = emptyList(),
    val summary: List<String> = emptyList(),
    val unread: Boolean = false,
)

@Serializable
data class ReportValue(
    val key: String,
    val label: String,
    /** kwh | pct | eur */
    val unit: String = "kwh",
    /** up | down | null = neutral */
    val better: String? = null,
    val value: Double? = null,
    val units: Int = 0,
    val complete: Boolean = true,
)

@Serializable
data class ReportComparison(
    val key: String,
    val label: String,
    val start: String,
    val unitsExpected: Int = 0,
    val available: Boolean = false,
    val metrics: List<ReportMetric> = emptyList(),
    val findings: List<String> = emptyList(),
)

@Serializable
data class ReportMetric(
    val key: String,
    val value: Double,
    val reference: Double,
    val diff: Double,
    val diffPct: Double? = null,
    /** full | common */
    val basis: String = "full",
    val units: Int = 0,
)

// --- Zählerstand zum Jahreswechsel (ems-stack PR #232, nach v0.28.0) ---
// Nur die Felder, die die App anzeigt.

/** GET /api/v1/supplier/overview */
@Serializable
data class SupplierOverview(
    /** null = nichts bekannt bzw. älteres EMS */
    val yearEndReadings: YearEndReadings? = null,
    val annualBillEnabled: Boolean = false,
)

@Serializable
data class YearEndReadings(
    /** ISO-Datum des 31.12. */
    val date: String,
    val readings: List<YearEndReading> = emptyList(),
)

@Serializable
data class YearEndReading(
    /** Bezug | Einspeisung */
    val label: String,
    val source: String? = null,
    val readAt: String? = null,
    /** null = nicht ermittelbar */
    val valueKwh: Double? = null,
    val calculated: Boolean = true,
    val approx: Boolean = false,
)

/** GET /api/v1/supplier/annual-bill */
@Serializable
data class AnnualBill(val consumption: AnnualConsumption = AnnualConsumption())

@Serializable
data class AnnualConsumption(
    /** Das EMS hat den Zählerstand zu Beginn selbst übernommen. */
    val startReadingAuto: Boolean = false,
)
